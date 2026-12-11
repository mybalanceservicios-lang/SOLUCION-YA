-- 1) El profesional confirma el precio después de la reserva
-- 2) Servicios fijos / planes de mantenimiento ofrecidos por el profesional
-- 3) Métricas para el panel de admin
-- 4) Conversaciones con la reputación del profesional (para ordenar propuestas)

-- ---------------------------------------------------------------------------
-- 1) Confirmación del precio por el profesional
-- ---------------------------------------------------------------------------
alter table public.bookings
  add column if not exists worker_price_ok    boolean,
  add column if not exists worker_price_claim numeric(12,2),
  add column if not exists worker_price_at    timestamptz;

-- El guard protege los campos nuevos (se cambian solo con answer_booking_price)
do $mig$
declare d text;
begin
  d := pg_get_functiondef('public.guard_booking_transition()'::regprocedure);
  if position('worker_price_ok' in d) = 0 then
    d := replace(d, 'new.price_flag, new.chat_amount_hint)', 'new.price_flag, new.chat_amount_hint, new.worker_price_ok, new.worker_price_claim, new.worker_price_at)');
    d := replace(d, E'old.price_flag,\n      old.chat_amount_hint)', E'old.price_flag,\n      old.chat_amount_hint, old.worker_price_ok, old.worker_price_claim, old.worker_price_at)');
    if position('old.worker_price_ok' in d) = 0 then raise exception 'no pude actualizar el guard'; end if;
    execute d;
  end if;
end $mig$;

create or replace function public.answer_booking_price(p_booking uuid, p_ok boolean, p_amount numeric default null)
returns public.bookings language plpgsql security definer set search_path = public as $$
declare b public.bookings; wname text;
begin
  select * into b from public.bookings where id = p_booking for update;
  if not found or b.worker_id <> auth.uid() then raise exception 'Reserva no encontrada'; end if;
  if b.kind <> 'job' then raise exception 'Esta reserva no necesita confirmar precio'; end if;
  if b.worker_price_ok is not null then raise exception 'Ya respondiste sobre el precio de esta reserva'; end if;
  if b.status not in ('pending_payment', 'paid') then raise exception 'Esta reserva ya no se puede revisar'; end if;
  if not p_ok and (p_amount is null or p_amount <= 0) then raise exception 'Poné el precio que habían acordado'; end if;
  select split_part(coalesce(full_name, 'El profesional'), ' ', 1) into wname from public.profiles where id = b.worker_id;

  perform set_config('app.internal_booking_update', 'on', true);
  update public.bookings set worker_price_ok = p_ok, worker_price_at = now(),
    worker_price_claim = case when p_ok then null else round(p_amount, 2) end
  where id = b.id returning * into b;

  if p_ok then
    perform private.chat_post(b.application_id, 'system',
      wname || ' confirmó el precio de la reserva: ' || private.money(b.amount) || '.', '{}'::jsonb);
  elsif b.status = 'pending_payment' then
    update public.bookings set status = 'cancelled', cancelled_by = 'worker', cancelled_at = now(),
      cancel_reason = 'El precio no coincide con lo acordado (' || private.money(p_amount) || ')'
    where id = b.id returning * into b;
    perform private.chat_post(b.application_id, 'system',
      wname || ' dice que el precio acordado era ' || private.money(p_amount) || ', no ' || private.money(b.amount)
      || '. La reserva se canceló sin cargo: volvé a reservar con el precio correcto.', '{}'::jsonb);
    perform private.notify(b.client_id, 'system', 'Revisá el precio de tu reserva',
      wname || ' dice que el precio acordado era ' || private.money(p_amount) || '. Volvé a reservar con ese precio.',
      'chat.html?a=' || b.application_id, false);
  else
    update public.bookings set price_flag = concat_ws(',', nullif(price_flag, ''), 'profesional_no_confirma') where id = b.id
      returning * into b;
    perform private.chat_post(b.application_id, 'system',
      wname || ' dice que el precio acordado era ' || private.money(p_amount) || ', no ' || private.money(b.amount)
      || '. Desde Solución Ya lo revisamos y les escribimos.', '{}'::jsonb);
    perform private.admin_event('price_flag', 'El profesional no confirma el precio',
      wname || ' dice que acordaron ' || private.money(p_amount) || ' y la reserva (ya paga) es por ' || private.money(b.amount) || '.',
      'chat.html?a=' || b.application_id, b.id, b.worker_id);
  end if;
  perform set_config('app.internal_booking_update', 'off', true);
  return b;
end;
$$;
revoke execute on function public.answer_booking_price(uuid, boolean, numeric) from public;
grant execute on function public.answer_booking_price(uuid, boolean, numeric) to authenticated;

-- Aviso al profesional cuando le reservan un trabajo, para que confirme el precio
create or replace function private.ask_price_confirmation()
returns trigger language plpgsql security definer set search_path = public as $$
declare cname text;
begin
  if new.kind = 'job' then
    select split_part(coalesce(full_name, 'El cliente'), ' ', 1) into cname from public.profiles where id = new.client_id;
    perform private.notify(new.worker_id, 'system', 'Confirmá el precio de tu reserva',
      cname || ' reservó por ' || private.money(new.amount) || '. Entrá al chat y confirmá si es el precio que acordaron.',
      'chat.html?a=' || new.application_id, false);
  end if;
  return new;
end;
$$;
drop trigger if exists bookings_ask_price on public.bookings;
create trigger bookings_ask_price after insert on public.bookings
  for each row execute function private.ask_price_confirmation();

-- ---------------------------------------------------------------------------
-- 2) Servicios fijos y planes de mantenimiento
-- ---------------------------------------------------------------------------
create table if not exists public.worker_services (
  id          uuid primary key default gen_random_uuid(),
  worker_id   uuid not null references public.profiles (id) on delete cascade,
  trade_id    text references public.trades (id),
  title       text not null check (length(trim(title)) between 4 and 80),
  description text check (description is null or length(description) <= 600),
  price       numeric(12,2) not null check (price >= 1000),
  frequency   text not null default 'unica' check (frequency in ('unica', 'semanal', 'quincenal', 'mensual')),
  active      boolean not null default true,
  created_at  timestamptz not null default now()
);
create index if not exists worker_services_worker on public.worker_services (worker_id) where active;
alter table public.worker_services enable row level security;
create policy "servicios ver" on public.worker_services for select using (active or worker_id = auth.uid() or private.is_admin());
create policy "servicios crear" on public.worker_services for insert with check (
  worker_id = auth.uid() and exists (select 1 from public.profiles where id = auth.uid() and role = 'worker'));
create policy "servicios editar" on public.worker_services for update using (worker_id = auth.uid()) with check (worker_id = auth.uid());
create policy "servicios borrar" on public.worker_services for delete using (worker_id = auth.uid());
grant select on public.worker_services to anon, authenticated;
grant insert, update, delete on public.worker_services to authenticated;

alter table public.jobs add column if not exists service_id uuid references public.worker_services (id) on delete set null;

-- El cliente pide un servicio fijo: se crea el pedido dirigido al profesional y la propuesta
-- con el precio fijo del servicio, y se abre el chat.
create or replace function public.request_service(p_service uuid, p_zone text, p_details text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare s public.worker_services; v_job uuid; v_app uuid; me uuid := auth.uid(); freq text;
begin
  if me is null then raise exception 'Iniciá sesión para pedir el servicio'; end if;
  select * into s from public.worker_services where id = p_service and active;
  if not found then raise exception 'Este servicio ya no está disponible'; end if;
  if s.worker_id = me then raise exception 'No podés pedir tu propio servicio'; end if;
  if length(trim(coalesce(p_zone, ''))) < 3 then raise exception 'Elegí tu zona'; end if;
  select id into v_app from public.applications a
   where a.worker_id = s.worker_id and a.status = 'pending'
     and a.job_id in (select id from public.jobs where client_id = me and service_id = s.id and status = 'open');
  if v_app is not null then return v_app; end if;

  freq := case s.frequency when 'semanal' then ' (semanal)' when 'quincenal' then ' (cada 15 días)'
                           when 'mensual' then ' (mensual)' else '' end;
  insert into public.jobs (client_id, target_worker_id, trade_id, title, description, zone, service_id)
  values (me, s.worker_id, s.trade_id, left(s.title || freq, 90),
          left(concat_ws(E'\n\n', 'Servicio fijo: ' || s.title, nullif(trim(coalesce(p_details, '')), '')), 1200),
          trim(p_zone), s.id)
  returning id into v_job;
  insert into public.applications (job_id, worker_id, initial_quote, quote_type, message)
  values (v_job, s.worker_id, s.price, 'fixed',
          left(concat_ws(E'\n', s.title || freq || ' — ' || private.money(s.price), nullif(s.description, '')), 1000))
  returning id into v_app;
  return v_app;
end;
$$;
revoke execute on function public.request_service(uuid, text, text) from public;
grant execute on function public.request_service(uuid, text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 3) Métricas del panel de admin
-- ---------------------------------------------------------------------------
create or replace function public.admin_metrics(p_days int default 30)
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare since timestamptz := date_trunc('day', now() at time zone 'America/Argentina/Buenos_Aires') at time zone 'America/Argentina/Buenos_Aires'
                             - make_interval(days => greatest(1, least(p_days, 365)) - 1);
  r jsonb;
begin
  if not private.is_admin() then raise exception 'Solo admin'; end if;
  with days as (
    select generate_series(since, now(), interval '1 day') as d),
  jb as (select j.*, (select min(a.created_at) from public.applications a where a.job_id = j.id) as first_app
         from public.jobs j where j.created_at >= since),
  bk as (select * from public.bookings where created_at >= since),
  per_day as (
    select to_char(d at time zone 'America/Argentina/Buenos_Aires', 'YYYY-MM-DD') as day,
      (select count(*) from jb where jb.created_at >= d and jb.created_at < d + interval '1 day') as jobs,
      (select count(*) from bk where bk.paid_at >= d and bk.paid_at < d + interval '1 day') as paid,
      (select coalesce(sum(amount), 0) from bk where bk.paid_at >= d and bk.paid_at < d + interval '1 day') as volume
    from days)
  select jsonb_build_object(
    'days', p_days,
    'jobs', (select count(*) from jb),
    'jobs_with_application', (select count(*) from jb where first_app is not null),
    'hours_to_first_application', (select round((extract(epoch from percentile_cont(0.5) within group (order by first_app - created_at)) / 3600.0)::numeric, 1)
                                   from jb where first_app is not null),
    'jobs_booked', (select count(distinct job_id) from bk where paid_at is not null),
    'bookings', (select count(*) from bk),
    'bookings_paid', (select count(*) from bk where paid_at is not null),
    'bookings_cancelled', (select count(*) from bk where status = 'cancelled'),
    'volume', (select coalesce(sum(amount), 0) from bk where paid_at is not null),
    'deposits', (select coalesce(sum(deposit_amount), 0) from bk where paid_at is not null),
    'commission', (select coalesce(sum(client_fee + worker_fee), 0) from bk where paid_at is not null and status <> 'cancelled'),
    'released', (select count(*) from bk where status = 'released'),
    'disputes', (select count(*) from bk where status in ('disputed', 'no_show_reported')),
    'new_clients', (select count(*) from public.profiles where role = 'client' and created_at >= since),
    'new_workers', (select count(*) from public.profiles where role = 'worker' and created_at >= since),
    'workers_verified', (select count(*) from public.profiles where role = 'worker' and verification_status = 'approved'),
    'workers_pending', (select count(*) from public.profiles where role = 'worker' and verification_status = 'pending'),
    'chat_flags', (select count(*) from public.chat_flags where created_at >= since),
    'per_day', (select jsonb_agg(to_jsonb(per_day) order by day) from per_day)
  ) into r;
  return r;
end;
$$;
revoke execute on function public.admin_metrics(int) from public;
grant execute on function public.admin_metrics(int) to authenticated;

-- ---------------------------------------------------------------------------
-- 4) Conversaciones con reputación del otro (para ordenar propuestas)
-- ---------------------------------------------------------------------------
drop function if exists public.my_conversations();
create function public.my_conversations()
returns table (application_id uuid, job_id uuid, job_title text, trade_id text, needs_diagnosis boolean,
               other_id uuid, other_name text, other_avatar text, other_verified boolean, i_am_client boolean,
               app_status text, quote_type text, initial_quote numeric, quote_max numeric,
               last_body text, last_kind text, last_mine boolean, last_at timestamptz, unread int, booking_status text,
               other_rating_avg numeric, other_rating_count int, other_jobs int, other_score numeric, other_level text,
               job_status text)
language sql stable security definer set search_path = public as $$
  select a.id, j.id, j.title, j.trade_id, j.needs_diagnosis,
         o.id, o.full_name, o.avatar_url, o.verification_status = 'approved', j.client_id = auth.uid(),
         a.status::text, a.quote_type, a.initial_quote, a.quote_max,
         lm.body, lm.kind, lm.sender_id = auth.uid(), coalesce(lm.created_at, a.created_at),
         (select count(*)::int from public.messages m
           where m.application_id = a.id and m.sender_id is distinct from auth.uid()
             and m.created_at > coalesce((select last_read_at from public.chat_reads r
                                          where r.application_id = a.id and r.user_id = auth.uid()), '-infinity')),
         (select b.status::text from public.bookings b where b.application_id = a.id order by b.created_at desc limit 1),
         o.rating_avg, o.rating_count, o.jobs_completed,
         case when j.client_id = auth.uid() then public.worker_score(o.id) end,
         case when j.client_id = auth.uid() then private.worker_level(o.jobs_completed, o.rating_avg, o.rating_count) end,
         j.status::text
  from public.applications a
  join public.jobs j on j.id = a.job_id
  join public.profiles o on o.id = case when j.client_id = auth.uid() then a.worker_id else j.client_id end
  left join lateral (select m.body, m.kind, m.sender_id, m.created_at from public.messages m
                     where m.application_id = a.id order by m.created_at desc limit 1) lm on true
  where auth.uid() in (a.worker_id, j.client_id) and a.status <> 'withdrawn'
  order by coalesce(lm.created_at, a.created_at) desc
  limit 200;
$$;
revoke execute on function public.my_conversations() from public;
grant execute on function public.my_conversations() to authenticated;
