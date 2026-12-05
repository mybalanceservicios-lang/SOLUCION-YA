-- Seguridad: las funciones internas no se pueden llamar desde la API pública.
-- 1) Los helpers de RLS pasan al esquema "private" (no expuesto por la API).
-- 2) Las funciones de triggers no se pueden ejecutar directamente.

create schema if not exists private;
grant usage on schema private to anon, authenticated;

alter function public.is_admin() set schema private;
alter function public.setting(text) set schema private;
alter function public.has_applied(uuid) set schema private;
alter function public.is_job_owner(uuid) set schema private;
alter function public.is_application_party(uuid) set schema private;

create or replace function public.protect_profile_fields()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  -- Las funciones internas (verificación, reseñas) activan este permiso
  -- solo durante su propia transacción.
  if not private.is_admin() and auth.uid() is not null
     and coalesce(current_setting('app.internal_profile_update', true), '') <> 'on' then
    new.role                := old.role;
    new.verification_status := old.verification_status;
    new.rating_avg          := old.rating_avg;
    new.rating_count        := old.rating_count;
    new.jobs_completed      := old.jobs_completed;
    new.is_pro              := old.is_pro;
  end if;
  return new;
end;
$$;

create or replace function public.sync_verification_status()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if tg_op = 'UPDATE' and not private.is_admin() and auth.uid() is not null then
    raise exception 'Solo un administrador puede revisar verificaciones';
  end if;
  if tg_op = 'INSERT' then
    new.status := 'pending';
  else
    new.reviewed_by := auth.uid();
    new.reviewed_at := now();
  end if;
  perform set_config('app.internal_profile_update', 'on', true);
  update public.profiles set verification_status = new.status where id = new.worker_id;
  perform set_config('app.internal_profile_update', 'off', true);
  return new;
end;
$$;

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
  new.client_fee := round(new.amount * private.setting('client_fee_rate'), 2);
  new.worker_fee := round(new.amount * private.setting('worker_fee_rate'), 2);
  if new.status = 'done_by_worker' and (tg_op = 'INSERT' or old.status <> 'done_by_worker') then
    new.done_at := now();
    new.auto_release_at := now() + make_interval(hours => private.setting('auto_release_hours')::int);
  end if;
  return new;
end;
$$;

create or replace function public.guard_booking_transition()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if auth.uid() is null or private.is_admin() then
    return new;  -- service role (webhooks de Mercado Pago, liberación automática) o admin
  end if;
  if new.amount <> old.amount or new.client_id <> old.client_id or new.worker_id <> old.worker_id then
    raise exception 'No se puede modificar el monto ni las partes de la reserva';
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
  if auth.uid() in (old.client_id, old.worker_id) and old.status = 'pending_payment' and new.status = 'cancelled' then
    return new;
  end if;
  raise exception 'Cambio de estado no permitido: % -> %', old.status, new.status;
end;
$$;

create or replace function public.guard_review_update()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if private.is_admin() or auth.uid() is null then
    return new;
  end if;
  if auth.uid() <> old.reviewee_id then
    raise exception 'Solo el calificado puede responder';
  end if;
  new.punctuality := old.punctuality; new.cleanliness := old.cleanliness;
  new.price := old.price; new.quality := old.quality; new.comment := old.comment;
  return new;
end;
$$;

revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.protect_profile_fields() from public, anon, authenticated;
revoke execute on function public.sync_verification_status() from public, anon, authenticated;
revoke execute on function public.check_application_allowed() from public, anon, authenticated;
revoke execute on function public.filter_message() from public, anon, authenticated;
revoke execute on function public.prepare_booking() from public, anon, authenticated;
revoke execute on function public.guard_booking_transition() from public, anon, authenticated;
revoke execute on function public.check_review_allowed() from public, anon, authenticated;
revoke execute on function public.guard_review_update() from public, anon, authenticated;
revoke execute on function public.refresh_rating() from public, anon, authenticated;
revoke execute on function public.count_completed_job() from public, anon, authenticated;
revoke execute on function public.mask_contact_info(text) from public, anon, authenticated;
