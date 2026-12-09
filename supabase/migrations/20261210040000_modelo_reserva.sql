-- Modelo de cobro "B": reserva por la app + resto en mano.
--   * El cliente paga por la app una RESERVA del 15 % del trabajo.
--       - 7 % es la comisión de la plataforma.
--       - 8 % es un adelanto para el profesional (se libera cuando el trabajo está hecho).
--   * El 85 % restante se lo paga el cliente al profesional en persona.
--   * Visitas de diagnóstico: se pagan completas por la app (reserva = 100 %), con la misma comisión del 7 %.
-- En la tabla: amount = precio total pactado; deposit_amount = lo que se paga por la app;
-- worker_fee = comisión de la plataforma; client_fee = 0 (el cliente no paga cargo extra).
-- worker_payout (generada) = amount - worker_fee = lo que cobra en total el profesional.
--
-- Cancelaciones con este modelo:
--   * Cliente con ≥ 24 h (o dentro de los 30 min si contrató para el mismo día): se le devuelve la reserva menos la comisión.
--   * Cliente con < 24 h: la reserva queda para el profesional (menos la comisión).
--   * Profesional cancela o no aparece: se le devuelve TODA la reserva al cliente (+ penalización si fue con < 24 h o no apareció).

update public.settings set value = 0    where key = 'client_fee_rate';
update public.settings set value = 0.07 where key = 'worker_fee_rate';
insert into public.settings (key, value) values ('deposit_rate', 0.15)
on conflict (key) do update set value = excluded.value;
delete from public.settings where key = 'late_cancel_rate';

alter table public.bookings
  add column deposit_amount numeric(12, 2) not null default 0 check (deposit_amount >= 0),
  add column balance_in_person numeric(12, 2) generated always as (amount - deposit_amount) stored,
  add column worker_advance numeric(12, 2) generated always as (deposit_amount - worker_fee) stored;

comment on column public.bookings.amount is 'Precio total pactado del trabajo';
comment on column public.bookings.deposit_amount is 'Reserva que el cliente paga por la app (15 %; 100 % en visitas de diagnóstico)';
comment on column public.bookings.worker_fee is 'Comisión de la plataforma (7 % del total), sale de la reserva';
comment on column public.bookings.worker_advance is 'Parte de la reserva que se libera al profesional';
comment on column public.bookings.balance_in_person is 'Lo que el cliente le paga en mano al profesional';

create or replace function public.prepare_booking()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    new.status := 'pending_payment';
  end if;
  if new.materials_advance > new.amount * private.setting('max_materials_advance_rate') then
    raise exception 'El anticipo de materiales supera el máximo permitido';
  end if;
  -- Comisiones y reserva: se calculan una sola vez (o si cambia el monto)
  if tg_op = 'INSERT' or new.amount <> old.amount then
    new.client_fee := round(new.amount * private.setting('client_fee_rate'), 2);
    new.worker_fee := round(new.amount * private.setting('worker_fee_rate'), 2);
    new.deposit_amount := case when new.kind = 'diagnosis' then new.amount
                               else round(new.amount * private.setting('deposit_rate'), 2) end;
  else
    new.client_fee := old.client_fee;
    new.worker_fee := old.worker_fee;
    new.deposit_amount := old.deposit_amount;
  end if;
  if new.status = 'paid' and (tg_op = 'INSERT' or old.status <> 'paid') then
    new.paid_at := now();
  elsif tg_op = 'INSERT' then
    new.paid_at := null;
  else
    new.paid_at := old.paid_at;
  end if;
  if new.status = 'done_by_worker' and (tg_op = 'INSERT' or old.status <> 'done_by_worker') then
    new.done_at := now();
    new.auto_release_at := now() + make_interval(hours => private.setting('auto_release_hours')::int);
  end if;
  return new;
end;
$$;

create or replace function public.cancel_booking(p_booking uuid, p_reason text default null)
returns public.bookings
language plpgsql security definer set search_path = public
as $$
declare
  b    public.bookings;
  me   uuid := auth.uid();
  late boolean;
begin
  select * into b from public.bookings where id = p_booking for update;
  if not found or me is null or me not in (b.client_id, b.worker_id) then
    raise exception 'Reserva no encontrada';
  end if;
  perform set_config('app.internal_booking_update', 'on', true);

  if b.status = 'pending_payment' then
    update public.bookings set status = 'cancelled', cancelled_by = case when me = b.client_id then 'client' else 'worker' end,
      cancelled_at = now(), cancel_reason = p_reason where id = b.id returning * into b;
    perform set_config('app.internal_booking_update', 'off', true);
    return b;
  end if;
  if b.status <> 'paid' then
    raise exception 'Esta reserva ya no se puede cancelar. Si hubo un problema, abrí un reclamo.';
  end if;

  late := b.scheduled_for is not null
          and b.scheduled_for - now() < make_interval(hours => private.setting('cancel_free_hours')::int);
  -- Contratado para el mismo día: 30 min para arrepentirse después de pagar
  if late and me = b.client_id and b.paid_at is not null
     and b.scheduled_for - b.paid_at < make_interval(hours => private.setting('cancel_free_hours')::int)
     and now() < b.paid_at + make_interval(mins => private.setting('same_day_grace_minutes')::int) then
    late := false;
  end if;

  if me = b.client_id then
    if late then
      -- La reserva queda para el profesional (menos la comisión)
      update public.bookings set refund_amount = 0, worker_compensation = b.deposit_amount - b.worker_fee,
        cancelled_by = 'client' where id = b.id;
    else
      -- Se devuelve la reserva menos la comisión
      update public.bookings set refund_amount = b.deposit_amount - b.worker_fee, worker_compensation = 0,
        cancelled_by = 'client' where id = b.id;
    end if;
  else
    -- Cancela el profesional: se devuelve toda la reserva
    update public.bookings set refund_amount = b.deposit_amount, worker_compensation = 0,
      cancelled_by = 'worker' where id = b.id;
    if late then
      insert into public.worker_penalties (worker_id, booking_id, reason) values (b.worker_id, b.id, 'late_cancel');
    end if;
    update public.jobs set status = 'open' where id = b.job_id and status = 'assigned';
  end if;

  update public.bookings set status = 'cancelled', cancelled_at = now(), cancel_reason = p_reason,
    refund_status = case when refund_amount > 0 then 'pending' else 'none' end
  where id = b.id returning * into b;
  perform set_config('app.internal_booking_update', 'off', true);
  return b;
end;
$$;

create or replace function private.resolve_no_shows()
returns int
language plpgsql security definer set search_path = public
as $$
declare n int := 0; r record;
begin
  perform set_config('app.internal_booking_update', 'on', true);
  for r in
    select * from public.bookings
    where status::text = 'no_show_reported'
      and no_show_reported_at < now() - make_interval(hours => private.setting('no_show_contest_hours')::int)
    for update
  loop
    update public.bookings set status = 'cancelled', cancelled_by = 'worker', cancelled_at = now(),
      cancel_reason = 'No se presentó', refund_amount = r.deposit_amount, worker_compensation = 0,
      refund_status = 'pending'
    where id = r.id;
    insert into public.worker_penalties (worker_id, booking_id, reason) values (r.worker_id, r.id, 'no_show');
    update public.jobs set status = 'open' where id = r.job_id and status = 'assigned';
    n := n + 1;
  end loop;
  perform set_config('app.internal_booking_update', 'off', true);
  return n;
end;
$$;

revoke execute on function public.prepare_booking() from public, anon, authenticated;
revoke execute on function private.resolve_no_shows() from public, anon, authenticated;
