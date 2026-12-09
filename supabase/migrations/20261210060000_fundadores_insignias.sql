-- Fundadores (0 % de comisión en sus primeros 3 trabajos) e insignias del perfil

insert into public.settings (key, value) values
  ('founder_limit', 100),       -- los primeros 100 profesionales
  ('founder_free_jobs', 3)      -- trabajos sin comisión
on conflict (key) do update set value = excluded.value;

alter table public.profiles
  add column if not exists is_founder     boolean not null default false,
  add column if not exists free_jobs_left integer not null default 0 check (free_jobs_left >= 0);

alter table public.bookings
  add column if not exists fee_waived boolean not null default false;

-- Los profesionales que ya existen (antes del lanzamiento) son fundadores
update public.profiles set is_founder = true, free_jobs_left = 3
where role = 'worker' and not is_founder
  and id in (select id from public.profiles where role = 'worker' order by created_at limit 100);

-- Al registrarse: si todavía hay lugar, es fundador
create or replace function private.assign_founder()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  new.is_founder := false;
  new.free_jobs_left := 0;
  if new.role = 'worker'
     and (select count(*) from public.profiles where is_founder) < private.setting('founder_limit') then
    new.is_founder := true;
    new.free_jobs_left := private.setting('founder_free_jobs')::int;
  end if;
  return new;
end;
$$;
revoke execute on function private.assign_founder() from public, anon, authenticated;
drop trigger if exists assign_founder on public.profiles;
create trigger assign_founder before insert on public.profiles
  for each row execute function private.assign_founder();

-- Nadie puede darse a sí mismo el beneficio
create or replace function public.protect_profile_fields()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if not private.is_admin() and auth.uid() is not null
     and coalesce(current_setting('app.internal_profile_update', true), '') <> 'on' then
    new.role                := old.role;
    new.verification_status := old.verification_status;
    new.rating_avg          := old.rating_avg;
    new.rating_count        := old.rating_count;
    new.jobs_completed      := old.jobs_completed;
    new.is_pro              := old.is_pro;
    new.is_founder          := old.is_founder;
    new.free_jobs_left      := old.free_jobs_left;
  end if;
  return new;
end;
$$;

-- Comisión: 0 si el profesional todavía tiene trabajos gratis
-- (se cuentan las reservas abiertas que ya usan el beneficio)
create or replace function public.prepare_booking()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  v_free int;
  v_in_use int;
begin
  if tg_op = 'INSERT' then
    new.status := 'pending_payment';
    select free_jobs_left into v_free from public.profiles where id = new.worker_id;
    select count(*) into v_in_use from public.bookings
      where worker_id = new.worker_id and fee_waived
        and status not in ('released', 'cancelled', 'refunded');
    new.fee_waived := coalesce(v_free, 0) > v_in_use;
  else
    new.fee_waived := old.fee_waived;
  end if;
  if new.materials_advance > new.amount * private.setting('max_materials_advance_rate') then
    raise exception 'El anticipo de materiales supera el máximo permitido';
  end if;
  if tg_op = 'INSERT' or new.amount <> old.amount then
    new.client_fee := round(new.amount * private.setting('client_fee_rate'), 2);
    new.worker_fee := case when new.fee_waived then 0
                           else round(new.amount * private.setting('worker_fee_rate'), 2) end;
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

-- Al terminar: suma el trabajo y, si usó el beneficio, descuenta uno
create or replace function public.count_completed_job()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'released' and old.status <> 'released' then
    new.released_at := now();
    perform set_config('app.internal_profile_update', 'on', true);
    update public.profiles
       set jobs_completed = jobs_completed + 1,
           free_jobs_left = case when new.fee_waived then greatest(free_jobs_left - 1, 0)
                                 else free_jobs_left end
     where id = new.worker_id;
    perform set_config('app.internal_profile_update', 'off', true);
    update public.jobs set status = 'completed' where id = new.job_id;
  end if;
  return new;
end;
$$;

-- Insignias: se calculan solas a partir del uso de la app
create or replace function public.worker_badges(p_worker uuid)
returns jsonb language sql stable security definer set search_path = public as $$
  with p as (select * from public.profiles where id = p_worker and role = 'worker'),
  repeat as (
    select count(*) as n from (
      select client_id from public.bookings
      where worker_id = p_worker and status = 'released'
      group by client_id having count(*) >= 2) t)
  select coalesce(jsonb_agg(b order by ord), '[]'::jsonb) from (
    select 1 ord, jsonb_build_object('code','verified','label','Identidad verificada','icon','shield-check') b
      from p where verification_status = 'approved'
    union all select 2, jsonb_build_object('code','founder','label','Fundador','icon','star') from p where is_founder
    union all select 3, jsonb_build_object('code','top_rated','label','Muy bien calificado','icon','award')
      from p where rating_count >= 5 and rating_avg >= 4.8
    union all select 4, jsonb_build_object('code','regulars','label','Clientes fijos','icon','repeat')
      from repeat where n >= 3
    union all select 5, jsonb_build_object('code','jobs','icon','briefcase','label',
        case when jobs_completed >= 100 then '100+ trabajos'
             when jobs_completed >= 25 then '25+ trabajos' else '5+ trabajos' end)
      from p where jobs_completed >= 5
    union all select 6, jsonb_build_object('code','reviews','icon','message-square','label',
        case when rating_count >= 50 then '50+ reseñas' else '10+ reseñas' end)
      from p where rating_count >= 10
  ) x;
$$;
grant execute on function public.worker_badges(uuid) to anon, authenticated;
