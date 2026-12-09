-- El permiso interno para tocar campos de cancelación se apaga al terminar cada función
-- (set_config local dura toda la transacción, no solo la función).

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

create or replace function public.report_no_show(p_booking uuid)
returns public.bookings
language plpgsql security definer set search_path = public
as $$
declare b public.bookings;
begin
  select * into b from public.bookings where id = p_booking for update;
  if not found or auth.uid() is distinct from b.client_id then
    raise exception 'Reserva no encontrada';
  end if;
  if b.status <> 'paid' or b.scheduled_for is null
     or now() < b.scheduled_for + make_interval(hours => private.setting('no_show_grace_hours')::int) then
    raise exception 'Todavía no podés reportar que no vino: esperá al menos una hora después del horario acordado.';
  end if;
  perform set_config('app.internal_booking_update', 'on', true);
  update public.bookings set status = 'no_show_reported', no_show_reported_at = now()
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
      cancel_reason = 'No se presentó', refund_amount = r.amount + r.client_fee, worker_compensation = 0,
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
