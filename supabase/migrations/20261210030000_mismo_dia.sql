-- Contrataciones para el mismo día: reglas propias.
--   * Si el turno se reservó con menos de 24 h de anticipación, el cliente puede cancelar gratis
--     (se le devuelve el trabajo, menos el cargo de servicio) dentro de los 30 min de haber pagado.
--     Después de eso aplica la seña, como cualquier cancelación tardía.
--   * Si cancela el profesional, se devuelve todo y hay penalización (como siempre que es con < 24 h).
-- Además: las comisiones se calculan una sola vez, al crear la reserva (o si cambia el monto),
-- para que un cambio futuro de porcentaje no afecte reservas ya hechas.

insert into public.settings (key, value) values ('same_day_grace_minutes', 30)
on conflict (key) do nothing;

alter table public.bookings add column paid_at timestamptz;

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
  if tg_op = 'INSERT' or new.amount <> old.amount then
    new.client_fee := round(new.amount * private.setting('client_fee_rate'), 2);
    new.worker_fee := round(new.amount * private.setting('worker_fee_rate'), 2);
  else
    new.client_fee := old.client_fee;
    new.worker_fee := old.worker_fee;
  end if;
  -- paid_at lo maneja solo este trigger (nadie puede correrlo a mano para ganar tiempo de arrepentimiento)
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
  b       public.bookings;
  me      uuid := auth.uid();
  late    boolean;
  sena    numeric(12, 2);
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
  -- Contratado para el mismo día (con menos de 24 h de anticipación): el cliente tiene
  -- un rato corto para arrepentirse gratis después de pagar; pasado eso, aplica la seña.
  if late and me = b.client_id and b.paid_at is not null
     and b.scheduled_for - b.paid_at < make_interval(hours => private.setting('cancel_free_hours')::int)
     and now() < b.paid_at + make_interval(mins => private.setting('same_day_grace_minutes')::int) then
    late := false;
  end if;

  if me = b.client_id then
    if late then
      sena := round(b.amount * private.setting('late_cancel_rate'), 2);
      update public.bookings set
        refund_amount = b.amount - sena,
        worker_compensation = sena - round(sena * private.setting('worker_fee_rate'), 2)
      where id = b.id;
    else
      update public.bookings set refund_amount = b.amount, worker_compensation = 0 where id = b.id;
    end if;
    update public.bookings set cancelled_by = 'client' where id = b.id;
  else
    -- Cancela el profesional: se devuelve todo
    update public.bookings set refund_amount = b.amount + b.client_fee, worker_compensation = 0,
      cancelled_by = 'worker' where id = b.id;
    if late then
      insert into public.worker_penalties (worker_id, booking_id, reason) values (b.worker_id, b.id, 'late_cancel');
    end if;
    -- El pedido vuelve a estar abierto para elegir a otro profesional
    update public.jobs set status = 'open' where id = b.job_id and status = 'assigned';
  end if;

  update public.bookings set status = 'cancelled', cancelled_at = now(), cancel_reason = p_reason,
    refund_status = case when refund_amount > 0 then 'pending' else 'none' end
  where id = b.id returning * into b;
  perform set_config('app.internal_booking_update', 'off', true);
  return b;
end;
$$;
