-- Reputación (niveles, clientes que repiten, comisión menor al repetir),
-- billetera interna con retiros, eventos para el admin (mails) y tareas automáticas.

create extension if not exists pg_net;
create extension if not exists pg_cron;

insert into public.settings (key, value) values
  ('repeat_fee_rate', 0.05),     -- comisión cuando el cliente vuelve a contratar al mismo profesional
  ('min_withdrawal', 10000),     -- retiro mínimo en pesos
  ('withdrawal_business_days', 2),
  ('overdue_hours', 24)          -- un trabajo pagado sin terminar X horas después de la fecha
on conflict (key) do update set value = excluded.value;

-- Configuración de texto (URLs internas)
create table if not exists private.kv (key text primary key, value text not null);
insert into private.kv values
  ('admin_email_function', 'https://snftrhdwvgkdasgyefkv.supabase.co/functions/v1/admin-email'),
  ('app_url', 'https://mybalanceservicios-lang.github.io/SOLUCION-YA/app/')
on conflict (key) do update set value = excluded.value;

alter table public.bookings
  add column if not exists is_repeat          boolean not null default false,
  add column if not exists worker_notified_at timestamptz,
  add column if not exists overdue_flagged_at timestamptz,
  add column if not exists payment_ref        text;

alter table public.verifications
  add column if not exists dni_full_name text;   -- lo carga el admin al aprobar

-- -------------------------------------------------------------------------
-- Comisión: 0 % fundador · 5 % si el cliente repite · 7 % el resto
-- -------------------------------------------------------------------------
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
    new.is_repeat := exists (select 1 from public.bookings
      where worker_id = new.worker_id and client_id = new.client_id and status = 'released');
    new.worker_notified_at := null;
    new.overdue_flagged_at := null;
  else
    new.fee_waived := old.fee_waived;
    new.is_repeat := old.is_repeat;
  end if;
  if new.materials_advance > new.amount * private.setting('max_materials_advance_rate') then
    raise exception 'El anticipo de materiales supera el máximo permitido';
  end if;
  if tg_op = 'INSERT' or new.amount <> old.amount then
    new.client_fee := round(new.amount * private.setting('client_fee_rate'), 2);
    new.worker_fee := case when new.fee_waived then 0
                           when new.is_repeat then round(new.amount * private.setting('repeat_fee_rate'), 2)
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

-- Los campos que maneja el admin tampoco los toca el cliente ni el profesional
create or replace function public.guard_booking_transition()
returns trigger language plpgsql security definer set search_path = public as $$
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
  if (new.worker_notified_at, new.overdue_flagged_at, new.payment_ref)
     is distinct from (old.worker_notified_at, old.overdue_flagged_at, old.payment_ref) then
    raise exception 'Ese dato lo maneja el administrador';
  end if;
  if new.status = old.status then
    return new;
  end if;
  if auth.uid() = old.worker_id and old.status = 'paid' and new.status = 'done_by_worker' then
    return new;
  end if;
  if auth.uid() = old.client_id and old.status = 'done_by_worker' and new.status in ('disputed', 'released') then
    return new;   -- el cliente confirma (libera) o reclama
  end if;
  if auth.uid() = old.worker_id and old.status::text = 'no_show_reported' and new.status = 'disputed' then
    return new;
  end if;
  if auth.uid() in (old.client_id, old.worker_id) and old.status = 'pending_payment' and new.status = 'cancelled' then
    return new;
  end if;
  raise exception 'Cambio de estado no permitido: % -> %', old.status, new.status;
end;
$$;

-- -------------------------------------------------------------------------
-- Reputación: nivel, clientes que repiten, puntaje para ordenar
-- -------------------------------------------------------------------------
create or replace function private.worker_level(p_jobs int, p_avg numeric, p_reviews int)
returns text language sql immutable as $$
  select case
    when p_jobs >= 75 and p_reviews >= 30 and p_avg >= 4.8 then 'top'
    when p_jobs >= 25 and p_reviews >= 10 and p_avg >= 4.6 then 'destacado'
    when p_jobs >= 5  and p_reviews >= 3  and p_avg >= 4.3 then 'confiable'
    else 'nuevo' end;
$$;

-- Promedio ponderado por antigüedad: una reseña de hace un año pesa la mitad
create or replace function public.worker_score(p_worker uuid)
returns numeric language sql stable security definer set search_path = public as $$
  with r as (
    select (punctuality + cleanliness + price + quality) / 4.0 as stars,
           power(0.5, extract(epoch from now() - created_at) / 86400 / 365.0) as w
    from public.reviews where reviewee_id = p_worker),
  agg as (select sum(stars * w) as sw, sum(w) as w from r),
  recent as (select count(*) as n from public.bookings
             where worker_id = p_worker and status = 'released' and released_at > now() - interval '60 days')
  select round(
    -- promedio con "prior" de 4 estrellas (2 reseñas virtuales) para no premiar 1 sola reseña de 5
    ((coalesce(agg.sw, 0) + 8) / (coalesce(agg.w, 0) + 2))
    * ln(2 + coalesce(agg.w, 0))
    + least(recent.n, 10) * 0.15, 4)
  from agg, recent;
$$;
grant execute on function public.worker_score(uuid) to anon, authenticated;

create or replace function public.worker_badges(p_worker uuid)
returns jsonb language sql stable security definer set search_path = public as $$
  with p as (select * from public.profiles where id = p_worker and role = 'worker'),
  rep as (
    select count(*) as n from (
      select client_id from public.bookings
      where worker_id = p_worker and status = 'released'
      group by client_id having count(*) >= 2) t),
  lvl as (select private.worker_level(jobs_completed, rating_avg, rating_count) as l from p)
  select coalesce(jsonb_agg(b order by ord), '[]'::jsonb) from (
    select 0 ord, jsonb_build_object('code', 'level_' || l, 'icon',
        case l when 'top' then 'crown' when 'destacado' then 'medal' when 'confiable' then 'thumbs-up' else 'sprout' end,
        'label', case l when 'top' then 'Nivel Top' when 'destacado' then 'Destacado'
                        when 'confiable' then 'Confiable' else 'Nuevo' end) b from lvl
    union all select 1, jsonb_build_object('code','verified','label','Identidad verificada','icon','shield-check')
      from p where verification_status = 'approved'
    union all select 2, jsonb_build_object('code','founder','label','Fundador','icon','star') from p where is_founder
    union all select 3, jsonb_build_object('code','top_rated','label','Muy bien calificado','icon','award')
      from p where rating_count >= 5 and rating_avg >= 4.8
    union all select 4, jsonb_build_object('code', case when n >= 3 then 'regulars' else 'repeat' end, 'icon','repeat',
        'label', case when n = 1 then '1 cliente lo volvió a contratar'
                      else n || ' clientes lo volvieron a contratar' end)
      from rep where n >= 1
    union all select 5, jsonb_build_object('code','reviews','icon','message-square','label',
        case when rating_count >= 50 then '50+ reseñas' else '10+ reseñas' end)
      from p where rating_count >= 10
  ) x;
$$;

-- -------------------------------------------------------------------------
-- Billetera interna
-- -------------------------------------------------------------------------
create table if not exists public.payout_accounts (
  worker_id   uuid primary key references public.profiles (id) on delete cascade,
  cbu_alias   text not null check (length(trim(cbu_alias)) between 6 and 40),
  holder_name text not null check (length(trim(holder_name)) between 3 and 80),
  updated_at  timestamptz not null default now()
);
alter table public.payout_accounts enable row level security;
create policy "cuenta ver"    on public.payout_accounts for select using (worker_id = auth.uid() or private.is_admin());
create policy "cuenta cargar" on public.payout_accounts for insert with check (worker_id = auth.uid());
create policy "cuenta editar" on public.payout_accounts for update using (worker_id = auth.uid()) with check (worker_id = auth.uid());

create table if not exists public.withdrawals (
  id            uuid primary key default gen_random_uuid(),
  worker_id     uuid not null references public.profiles (id) on delete cascade,
  amount        numeric(12,2) not null check (amount > 0),
  status        text not null default 'requested' check (status in ('requested', 'paid', 'rejected')),
  cbu_alias     text not null,
  holder_name   text not null,
  dni_name      text,
  name_matches  boolean not null default false,
  requested_at  timestamptz not null default now(),
  due_at        timestamptz not null,
  processed_at  timestamptz,
  processed_by  uuid references public.profiles (id),
  transfer_ref  text,
  reject_reason text
);
alter table public.withdrawals enable row level security;
create policy "retiros ver" on public.withdrawals for select using (worker_id = auth.uid() or private.is_admin());

create table if not exists public.wallet_entries (
  id            uuid primary key default gen_random_uuid(),
  worker_id     uuid not null references public.profiles (id) on delete cascade,
  amount        numeric(12,2) not null check (amount <> 0),
  kind          text not null check (kind in ('earning', 'compensation', 'withdrawal', 'withdrawal_reversal', 'adjustment')),
  booking_id    uuid references public.bookings (id) on delete set null,
  withdrawal_id uuid references public.withdrawals (id) on delete set null,
  note          text,
  created_by    uuid references public.profiles (id),
  created_at    timestamptz not null default now()
);
create unique index if not exists wallet_one_per_booking on public.wallet_entries (booking_id, kind) where booking_id is not null;
create index if not exists wallet_worker on public.wallet_entries (worker_id, created_at desc);
alter table public.wallet_entries enable row level security;
create policy "billetera ver" on public.wallet_entries for select using (worker_id = auth.uid() or private.is_admin());

create or replace function public.wallet_balance(p_worker uuid default auth.uid())
returns numeric language sql stable security definer set search_path = public as $$
  select coalesce(sum(amount), 0) from public.wallet_entries
  where worker_id = p_worker and (p_worker = auth.uid() or private.is_admin());
$$;
grant execute on function public.wallet_balance(uuid) to authenticated;

-- Se acredita sola: adelanto al liberar, compensación si el cliente cancela tarde
create or replace function private.wallet_from_booking()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'released' and old.status <> 'released' and new.worker_advance > 0 then
    insert into public.wallet_entries (worker_id, amount, kind, booking_id, note)
    values (new.worker_id, new.worker_advance, 'earning', new.id,
            case when new.kind = 'diagnosis' then 'Visita de diagnóstico' else 'Adelanto de la reserva' end)
    on conflict do nothing;
  elsif new.status = 'cancelled' and old.status <> 'cancelled' and coalesce(new.worker_compensation, 0) > 0 then
    insert into public.wallet_entries (worker_id, amount, kind, booking_id, note)
    values (new.worker_id, new.worker_compensation, 'compensation', new.id, 'Cancelación tardía del cliente')
    on conflict do nothing;
  end if;
  return null;
end;
$$;
revoke execute on function private.wallet_from_booking() from public, anon, authenticated;
drop trigger if exists bookings_wallet on public.bookings;
create trigger bookings_wallet after update on public.bookings
  for each row execute function private.wallet_from_booking();

create or replace function private.norm_name(t text)
returns text[] language sql immutable as $$
  select coalesce(array_agg(w), '{}') from regexp_split_to_table(
    regexp_replace(lower(translate(coalesce(t, ''), 'áéíóúüñÁÉÍÓÚÜÑ', 'aeiouunaeiouun')), '[^a-z ]', ' ', 'g'),
    '\s+') w where length(w) > 1;
$$;

create or replace function private.add_business_days(p_from timestamptz, p_days int)
returns timestamptz language plpgsql immutable as $$
declare d timestamptz := p_from; n int := 0;
begin
  while n < p_days loop
    d := d + interval '1 day';
    if extract(isodow from d at time zone 'America/Argentina/Buenos_Aires') < 6 then n := n + 1; end if;
  end loop;
  return d;
end;
$$;

create or replace function public.request_withdrawal(p_amount numeric)
returns public.withdrawals language plpgsql security definer set search_path = public as $$
declare
  me public.profiles;
  acc public.payout_accounts;
  v_dni text;
  v_balance numeric;
  w public.withdrawals;
begin
  select * into me from public.profiles where id = auth.uid();
  if me.id is null or me.role <> 'worker' then raise exception 'Solo los profesionales pueden retirar'; end if;
  if me.verification_status <> 'approved' then raise exception 'Necesitás tener la identidad verificada para retirar'; end if;
  select * into acc from public.payout_accounts where worker_id = me.id;
  if acc.worker_id is null then raise exception 'Cargá primero tu CBU o alias'; end if;
  if p_amount is null or p_amount < private.setting('min_withdrawal') then
    raise exception 'El retiro mínimo es de $%', to_char(private.setting('min_withdrawal'), 'FM999G999G999');
  end if;
  if exists (select 1 from public.withdrawals where worker_id = me.id and status = 'requested') then
    raise exception 'Ya tenés un retiro en curso';
  end if;
  perform pg_advisory_xact_lock(hashtext(me.id::text));
  select coalesce(sum(amount), 0) into v_balance from public.wallet_entries where worker_id = me.id;
  if p_amount > v_balance then raise exception 'No tenés saldo suficiente'; end if;
  select dni_full_name into v_dni from public.verifications
    where worker_id = me.id and status = 'approved' order by reviewed_at desc nulls last limit 1;
  insert into public.withdrawals (worker_id, amount, cbu_alias, holder_name, dni_name, name_matches, due_at)
  values (me.id, round(p_amount, 2), acc.cbu_alias, acc.holder_name, v_dni,
          v_dni is not null and private.norm_name(v_dni) <@ private.norm_name(acc.holder_name),
          private.add_business_days(now(), private.setting('withdrawal_business_days')::int))
  returning * into w;
  insert into public.wallet_entries (worker_id, amount, kind, withdrawal_id, note)
  values (me.id, -w.amount, 'withdrawal', w.id, 'Retiro solicitado');
  return w;
end;
$$;
grant execute on function public.request_withdrawal(numeric) to authenticated;

create or replace function public.admin_process_withdrawal(p_id uuid, p_action text, p_note text default null)
returns public.withdrawals language plpgsql security definer set search_path = public as $$
declare w public.withdrawals;
begin
  if not private.is_admin() then raise exception 'Solo administradores'; end if;
  select * into w from public.withdrawals where id = p_id for update;
  if w.id is null or w.status <> 'requested' then raise exception 'Ese retiro ya fue procesado'; end if;
  if p_action = 'paid' then
    update public.withdrawals set status = 'paid', processed_at = now(), processed_by = auth.uid(), transfer_ref = p_note
      where id = p_id returning * into w;
    perform private.notify(w.worker_id, 'withdrawal', 'Te transferimos tu retiro',
      format('Te enviamos $%s a %s.', to_char(w.amount, 'FM999G999G999'), w.cbu_alias), 'billetera.html', false);
  elsif p_action = 'rejected' then
    update public.withdrawals set status = 'rejected', processed_at = now(), processed_by = auth.uid(), reject_reason = p_note
      where id = p_id returning * into w;
    insert into public.wallet_entries (worker_id, amount, kind, withdrawal_id, note, created_by)
    values (w.worker_id, w.amount, 'withdrawal_reversal', w.id, 'Retiro rechazado: ' || coalesce(p_note, ''), auth.uid());
    perform private.notify(w.worker_id, 'withdrawal', 'No pudimos hacer tu retiro',
      coalesce(p_note, 'Revisá tus datos de cobro.') || ' La plata volvió a tu saldo.', 'billetera.html', false);
  else
    raise exception 'Acción inválida';
  end if;
  return w;
end;
$$;
grant execute on function public.admin_process_withdrawal(uuid, text, text) to authenticated;

create or replace function public.admin_adjust_wallet(p_worker uuid, p_amount numeric, p_note text)
returns void language plpgsql security definer set search_path = public as $$
begin
  if not private.is_admin() then raise exception 'Solo administradores'; end if;
  if coalesce(trim(p_note), '') = '' then raise exception 'Escribí el motivo del ajuste'; end if;
  insert into public.wallet_entries (worker_id, amount, kind, note, created_by)
  values (p_worker, round(p_amount, 2), 'adjustment', p_note, auth.uid());
end;
$$;
grant execute on function public.admin_adjust_wallet(uuid, numeric, text) to authenticated;

-- Los avisos nuevos (retiros) también se guardan en notifications
alter table public.notifications drop constraint if exists notifications_kind_check;
alter table public.notifications add constraint notifications_kind_check
  check (kind in ('booking_paid', 'direct_job', 'new_application', 'withdrawal', 'review_request', 'job_done', 'system'));

-- -------------------------------------------------------------------------
-- Reseñas: el admin puede corregir o borrar; el promedio se recalcula
-- -------------------------------------------------------------------------
create or replace function public.refresh_rating()
returns trigger language plpgsql security definer set search_path = public as $$
declare v_id uuid := case when tg_op = 'DELETE' then old.reviewee_id else new.reviewee_id end;
begin
  perform set_config('app.internal_profile_update', 'on', true);
  update public.profiles p set
    rating_avg = coalesce((
      select round(avg((r.punctuality + r.cleanliness + r.price + r.quality) / 4.0), 2)
      from public.reviews r where r.reviewee_id = p.id), 0),
    rating_count = (select count(*) from public.reviews r where r.reviewee_id = p.id)
  where p.id = v_id;
  perform set_config('app.internal_profile_update', 'off', true);
  return null;
end;
$$;
drop trigger if exists reviews_refresh_rating on public.reviews;
create trigger reviews_refresh_rating after insert or update or delete on public.reviews
  for each row execute function public.refresh_rating();
drop policy if exists "resenas borrar admin" on public.reviews;
create policy "resenas borrar admin" on public.reviews for delete using (private.is_admin());

-- -------------------------------------------------------------------------
-- Eventos para el admin (panel + mail)
-- -------------------------------------------------------------------------
create table if not exists public.admin_events (
  id           uuid primary key default gen_random_uuid(),
  kind         text not null check (kind in ('booking_paid', 'job_done', 'problem', 'cancelled', 'overdue',
                                             'new_worker', 'verification', 'withdrawal')),
  title        text not null,
  body         text not null,
  link         text,
  booking_id   uuid references public.bookings (id) on delete set null,
  worker_id    uuid references public.profiles (id) on delete set null,
  created_at   timestamptz not null default now(),
  email_status text not null default 'pending' check (email_status in ('pending', 'sent', 'failed', 'skipped')),
  email_error  text,
  emailed_at   timestamptz
);
create index if not exists admin_events_pending on public.admin_events (created_at) where email_status = 'pending';
alter table public.admin_events enable row level security;
create policy "eventos admin" on public.admin_events for select using (private.is_admin());

create or replace function private.money(n numeric)
returns text language sql immutable as $$ select '$' || replace(to_char(coalesce(n, 0), 'FM999,999,999'), ',', '.'); $$;

create or replace function private.when_text(t timestamptz)
returns text language sql stable as $$
  select case when t is null then 'a coordinar' else
    (array['lunes','martes','miércoles','jueves','viernes','sábado','domingo'])
      [extract(isodow from t at time zone 'America/Argentina/Buenos_Aires')::int]
    || ' ' || to_char(t at time zone 'America/Argentina/Buenos_Aires', 'DD/MM "a las" HH24:MI') end;
$$;

create or replace function private.person_line(p_id uuid, p_with_trades boolean)
returns text language sql stable security definer set search_path = public as $$
  select coalesce(p.full_name, 'Sin nombre')
    || case when p_with_trades then coalesce(' (' || (select string_agg(t.name, ', ') from public.worker_trades wt
              join public.trades t on t.id = wt.trade_id where wt.worker_id = p.id) || ')', '') else '' end
    || coalesce(' · ' || nullif(split_part(p.zone, ',', 1), ''), '')
    || coalesce(' · ' || c.phone, ' · sin teléfono')
  from public.profiles p left join public.private_contacts c on c.user_id = p.id where p.id = p_id;
$$;

create or replace function private.admin_event(p_kind text, p_title text, p_body text, p_link text,
                                               p_booking uuid, p_worker uuid)
returns void language plpgsql security definer set search_path = public, extensions as $$
declare v_url text;
begin
  insert into public.admin_events (kind, title, body, link, booking_id, worker_id)
  values (p_kind, p_title, p_body, coalesce(p_link, 'admin.html'), p_booking, p_worker);
  select value into v_url from private.kv where key = 'admin_email_function';
  if v_url is not null then
    begin
      perform net.http_post(url := v_url, body := '{}'::jsonb,
                            headers := '{"Content-Type": "application/json"}'::jsonb, timeout_milliseconds := 5000);
    exception when others then null;   -- si falla el aviso, el mail sale en la próxima pasada del cron
    end;
  end if;
end;
$$;

create or replace function private.booking_admin_events()
returns trigger language plpgsql security definer set search_path = public as $$
declare j public.jobs; tname text; body text;
begin
  select * into j from public.jobs where id = new.job_id;
  select name into tname from public.trades where id = j.trade_id;
  body := format(E'Servicio: %s — %s\nFecha: %s\nCliente: %s\nProfesional: %s\nPresupuesto: %s · Reserva: %s',
    coalesce(tname, 'Sin oficio'), j.title, private.when_text(new.scheduled_for),
    private.person_line(new.client_id, false), private.person_line(new.worker_id, true),
    private.money(new.amount), private.money(new.deposit_amount));
  if new.status = 'paid' and (tg_op = 'INSERT' or old.status <> 'paid') then
    perform private.admin_event('booking_paid',
      case when new.kind = 'diagnosis' then 'Nueva visita de diagnóstico' else 'Nueva reserva' end,
      body, 'admin.html#reservas', new.id, new.worker_id);
  elsif tg_op = 'UPDATE' and new.status <> old.status then
    if new.status = 'done_by_worker' then
      perform private.admin_event('job_done', 'Trabajo completado', body
        || E'\nSe libera solo el ' || private.when_text(new.auto_release_at) || ' si el cliente no reclama.',
        'admin.html#reservas', new.id, new.worker_id);
    elsif new.status = 'disputed' or new.status::text = 'no_show_reported' then
      perform private.admin_event('problem',
        case when new.status = 'disputed' then 'Nuevo reclamo' else 'El profesional no se presentó' end,
        body || coalesce(E'\nMotivo: ' || new.dispute_reason, ''), 'admin.html#reservas', new.id, new.worker_id);
    elsif new.status = 'cancelled' and old.status <> 'pending_payment' then
      perform private.admin_event('cancelled', 'Reserva cancelada', body
        || E'\nCanceló: ' || coalesce(new.cancelled_by::text, '—')
        || E'\nDevolver al cliente: ' || private.money(new.refund_amount)
        || E'\nAl profesional: ' || private.money(new.worker_compensation),
        'admin.html#reservas', new.id, new.worker_id);
    end if;
  end if;
  return null;
end;
$$;
drop trigger if exists bookings_admin_events on public.bookings;
create trigger bookings_admin_events after insert or update on public.bookings
  for each row execute function private.booking_admin_events();

create or replace function private.worker_admin_events()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if tg_table_name = 'profiles' then
    if new.role = 'worker' then
      perform private.admin_event('new_worker', 'Nuevo profesional registrado',
        'Se registró ' || coalesce(new.full_name, 'un profesional') || coalesce(' · ' || new.zone, '')
        || '. Cuando suba el DNI y la selfie te llega otro aviso para aprobarlo.',
        'admin.html#profesionales', null, new.id);
    end if;
  elsif tg_table_name = 'verifications' then
    perform private.admin_event('verification', 'Verificación para aprobar',
      private.person_line(new.worker_id, true) || E'\nSubió DNI y selfie. Revisalo en el panel.',
      'admin.html#verificaciones', null, new.worker_id);
  elsif tg_table_name = 'withdrawals' then
    perform private.admin_event('withdrawal', 'Solicitud de retiro',
      format(E'Profesional: %s\nMonto: %s\nCBU/alias: %s\nTitular: %s%s\nPagar antes del %s',
        private.person_line(new.worker_id, false), private.money(new.amount), new.cbu_alias, new.holder_name,
        case when new.name_matches then ' (coincide con el DNI)' else ' ⚠ NO coincide con el DNI' end,
        private.when_text(new.due_at)),
      'admin.html#retiros', null, new.worker_id);
  end if;
  return null;
end;
$$;
drop trigger if exists profiles_admin_events on public.profiles;
create trigger profiles_admin_events after insert on public.profiles
  for each row execute function private.worker_admin_events();
drop trigger if exists verifications_admin_events on public.verifications;
create trigger verifications_admin_events after insert on public.verifications
  for each row execute function private.worker_admin_events();
drop trigger if exists withdrawals_admin_events on public.withdrawals;
create trigger withdrawals_admin_events after insert on public.withdrawals
  for each row execute function private.worker_admin_events();

-- -------------------------------------------------------------------------
-- Tareas automáticas (cron)
-- -------------------------------------------------------------------------
create or replace function private.auto_release()
returns int language plpgsql security definer set search_path = public as $$
declare n int;
begin
  perform set_config('app.internal_booking_update', 'on', true);
  update public.bookings set status = 'released'
   where status = 'done_by_worker' and auto_release_at < now();
  get diagnostics n = row_count;
  perform set_config('app.internal_booking_update', 'off', true);
  return n;
end;
$$;

create or replace function private.flag_overdue()
returns int language plpgsql security definer set search_path = public as $$
declare b record; n int := 0; j public.jobs;
begin
  for b in select * from public.bookings
     where status = 'paid' and overdue_flagged_at is null and scheduled_for is not null
       and scheduled_for < now() - make_interval(hours => private.setting('overdue_hours')::int)
  loop
    select * into j from public.jobs where id = b.job_id;
    perform set_config('app.internal_booking_update', 'on', true);
    update public.bookings set overdue_flagged_at = now() where id = b.id;
    perform set_config('app.internal_booking_update', 'off', true);
    perform private.admin_event('overdue', 'Trabajo sin confirmar',
      format(E'"%s" era el %s y nadie lo marcó como terminado.\nCliente: %s\nProfesional: %s',
        j.title, private.when_text(b.scheduled_for),
        private.person_line(b.client_id, false), private.person_line(b.worker_id, true)),
      'admin.html#reservas', b.id, b.worker_id);
    n := n + 1;
  end loop;
  return n;
end;
$$;

create or replace function private.ping_admin_email()
returns void language plpgsql security definer set search_path = public, extensions as $$
declare v_url text;
begin
  if exists (select 1 from public.admin_events where email_status = 'pending') then
    select value into v_url from private.kv where key = 'admin_email_function';
    perform net.http_post(url := v_url, body := '{}'::jsonb, headers := '{"Content-Type": "application/json"}'::jsonb);
  end if;
end;
$$;

revoke execute on function private.auto_release(), private.flag_overdue(), private.ping_admin_email(),
  private.admin_event(text, text, text, text, uuid, uuid), private.booking_admin_events(), private.worker_admin_events()
  from public, anon, authenticated;

select cron.unschedule(jobname) from cron.job
 where jobname in ('sy_no_shows', 'sy_auto_release', 'sy_overdue', 'sy_admin_email');
select cron.schedule('sy_no_shows',     '*/15 * * * *', 'select private.resolve_no_shows()');
select cron.schedule('sy_auto_release', '*/15 * * * *', 'select private.auto_release()');
select cron.schedule('sy_overdue',      '7 * * * *',    'select private.flag_overdue()');
select cron.schedule('sy_admin_email',  '*/10 * * * *', 'select private.ping_admin_email()');
