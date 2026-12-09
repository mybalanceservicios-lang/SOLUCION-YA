-- Política de cancelación (desde el día 1)
-- El cliente paga todo por adelantado y la plata queda retenida. La "seña" es la
-- parte que se queda el profesional si el cliente cancela tarde.
--   * Cliente cancela con ≥ 24 h: se le devuelve el trabajo; la plataforma se queda su cargo de servicio (5 %).
--   * Cliente cancela con < 24 h: la seña (20 % del trabajo) va al profesional (menos su 5 %); el resto se devuelve.
--   * Profesional cancela o no aparece: se le devuelve TODO al cliente (incluido el 5 %) y el profesional
--     recibe una penalización (si cancela con ≥ 24 h, solo devolución, sin penalización).
--   * 3 penalizaciones en 90 días: no puede postularse hasta que bajen.
-- El movimiento de plata real (devoluciones en Mercado Pago) lo hace el backend leyendo refund_status = 'pending'.

alter type public.booking_status add value if not exists 'no_show_reported';

insert into public.settings (key, value) values
  ('cancel_free_hours', 24),          -- antes de esto, cancelar es gratis (menos el cargo de servicio)
  ('late_cancel_rate', 0.20),         -- seña para el profesional si el cliente cancela tarde
  ('no_show_grace_hours', 1),         -- desde cuándo el cliente puede decir "no vino"
  ('no_show_contest_hours', 24),      -- tiempo del profesional para rechazar el reporte
  ('penalty_window_days', 90),
  ('penalty_limit', 3)
on conflict (key) do nothing;

alter table public.bookings
  add column cancelled_by         text check (cancelled_by in ('client', 'worker', 'admin')),
  add column cancelled_at         timestamptz,
  add column cancel_reason        text check (char_length(cancel_reason) <= 500),
  add column refund_amount        numeric(12, 2) not null default 0 check (refund_amount >= 0),
  add column worker_compensation  numeric(12, 2) not null default 0 check (worker_compensation >= 0),
  add column refund_status        text not null default 'none' check (refund_status in ('none', 'pending', 'done')),
  add column no_show_reported_at  timestamptz;

create table public.worker_penalties (
  id          uuid primary key default gen_random_uuid(),
  worker_id   uuid not null references public.profiles (id) on delete cascade,
  booking_id  uuid references public.bookings (id),
  reason      text not null check (reason in ('no_show', 'late_cancel')),
  created_at  timestamptz not null default now()
);
create index worker_penalties_worker_idx on public.worker_penalties (worker_id, created_at desc);
alter table public.worker_penalties enable row level security;
create policy "penalizaciones lectura" on public.worker_penalties for select
  using (worker_id = auth.uid() or private.is_admin());

-- Solo las funciones de abajo (o el backend/admin) pueden tocar los campos de cancelación
create or replace function public.guard_booking_transition()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if auth.uid() is null or private.is_admin()
     or current_setting('app.internal_booking_update', true) = 'on' then
    return new;
  end if;
  if new.amount <> old.amount or new.client_id <> old.client_id or new.worker_id <> old.worker_id then
    raise exception 'No se puede modificar el monto ni las partes de la reserva';
  end if;
  if (new.cancelled_by, new.cancelled_at, new.cancel_reason, new.refund_amount, new.worker_compensation,
      new.refund_status, new.no_show_reported_at)
     is distinct from
     (old.cancelled_by, old.cancelled_at, old.cancel_reason, old.refund_amount, old.worker_compensation,
      old.refund_status, old.no_show_reported_at) then
    raise exception 'Las cancelaciones se hacen desde la opción Cancelar';
  end if;
  if new.status = old.status then
    return new;
  end if;
  if auth.uid() = old.worker_id and old.status = 'paid' and new.status = 'done_by_worker' then
    return new;
  end if;
  if auth.uid() = old.client_id and old.status = 'done_by_worker' and new.status = 'disputed' then
    return new;
  end if;
  -- El profesional rechaza un reporte de "no vino": pasa a reclamo y lo resuelve un admin
  if auth.uid() = old.worker_id and old.status::text = 'no_show_reported' and new.status = 'disputed' then
    return new;
  end if;
  if auth.uid() in (old.client_id, old.worker_id) and old.status = 'pending_payment' and new.status = 'cancelled' then
    return new;
  end if;
  raise exception 'Cambio de estado no permitido: % -> %', old.status, new.status;
end;
$$;

-- Penalizaciones vigentes de un profesional
create or replace function private.active_penalties(p_worker uuid)
returns int
language sql stable security definer set search_path = public
as $$
  select count(*)::int from public.worker_penalties
  where worker_id = p_worker
    and created_at > now() - make_interval(days => private.setting('penalty_window_days')::int);
$$;

-- Cancelar una reserva (cliente o profesional)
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
  return b;
end;
$$;

-- El cliente avisa que el profesional no vino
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
  return b;
end;
$$;

-- Lo corre el backend (cron): si el profesional no rechazó el reporte a tiempo,
-- se devuelve todo al cliente y se aplica la penalización.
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
  return n;
end;
$$;

-- Con 3 penalizaciones en 90 días no se puede postular
create or replace function public.check_application_allowed()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if not exists (
    select 1 from public.profiles
    where id = new.worker_id and role = 'worker' and verification_status = 'approved'
  ) then
    raise exception 'Necesitás tener la identidad verificada para postularte';
  end if;
  if private.active_penalties(new.worker_id) >= private.setting('penalty_limit')::int then
    raise exception 'Tenés postulaciones suspendidas por cancelaciones o ausencias recientes';
  end if;
  if not exists (select 1 from public.jobs where id = new.job_id and status = 'open') then
    raise exception 'Este trabajo ya no recibe postulaciones';
  end if;
  return new;
end;
$$;

revoke execute on function public.guard_booking_transition() from public, anon, authenticated;
revoke execute on function public.check_application_allowed() from public, anon, authenticated;
revoke execute on function private.active_penalties(uuid) from public, anon, authenticated;
revoke execute on function private.resolve_no_shows() from public, anon, authenticated;
revoke execute on function public.cancel_booking(uuid, text) from public, anon;
revoke execute on function public.report_no_show(uuid) from public, anon;
grant execute on function public.cancel_booking(uuid, text) to authenticated;
grant execute on function public.report_no_show(uuid) to authenticated;
