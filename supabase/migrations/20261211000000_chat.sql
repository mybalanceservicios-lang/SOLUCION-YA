-- Chat por postulación: mensajes con fotos y videos, tarjetas del sistema, reservar desde el chat,
-- pregunta de diagnóstico, completar trabajo con fotos (publicación), reseña desde el chat,
-- pedir un trabajo nuevo, favoritos y no leídos.

-- -------------------------------------------------------------------------
-- Mensajes
-- -------------------------------------------------------------------------
alter table public.messages alter column sender_id drop not null;   -- null = mensaje del sistema
alter table public.messages
  add column if not exists kind       text not null default 'text',
  add column if not exists meta       jsonb not null default '{}'::jsonb,
  add column if not exists media_type text;
alter table public.messages drop constraint if exists messages_kind_check;
alter table public.messages add constraint messages_kind_check check (kind in
  ('text', 'media', 'system', 'booking', 'job_done', 'diag_done', 'review', 'job_request'));
alter table public.messages drop constraint if exists messages_media_type_check;
alter table public.messages add constraint messages_media_type_check check (media_type is null or media_type in ('image', 'video'));
create index if not exists messages_app_time on public.messages (application_id, created_at);

-- Los usuarios solo mandan texto o archivos, y el archivo tiene que ser de esta conversación
drop policy if exists "mensajes enviar" on public.messages;
create policy "mensajes enviar" on public.messages for insert with check (
  sender_id = auth.uid() and private.is_application_party(application_id) and kind in ('text', 'media'));

create or replace function public.filter_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare masked text;
begin
  if new.sender_id is not null and auth.uid() is not null then
    new.meta := '{}'::jsonb;
    if new.kind = 'media' then
      if new.media_url is null or new.media_url not like new.application_id::text || '/%'
         or new.media_type is null then
        raise exception 'Archivo inválido';
      end if;
    else
      new.media_url := null; new.media_type := null;
      if length(trim(coalesce(new.body, ''))) = 0 then raise exception 'El mensaje está vacío'; end if;
    end if;
    if length(new.body) > 2000 then raise exception 'El mensaje es muy largo'; end if;
  end if;
  masked := public.mask_contact_info(new.body);
  if masked <> coalesce(new.body, '') then
    new.body := masked;
    new.flagged := true;
  end if;
  if new.transcript is not null then
    masked := public.mask_contact_info(new.transcript);
    if masked <> new.transcript then
      new.transcript := masked;
      new.flagged := true;
    end if;
  end if;
  return new;
end;
$$;

create or replace function private.chat_post(p_app uuid, p_kind text, p_body text, p_meta jsonb default '{}'::jsonb)
returns void language sql security definer set search_path = public as $$
  insert into public.messages (application_id, sender_id, kind, body, meta)
  values (p_app, null, p_kind, coalesce(p_body, ''), coalesce(p_meta, '{}'::jsonb));
$$;
revoke execute on function private.chat_post(uuid, text, text, jsonb) from public, anon, authenticated;

-- Fotos y videos del chat: bucket privado, carpeta = id de la conversación
insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('chat', 'chat', false, 52428800,
        array['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'video/mp4', 'video/quicktime', 'video/webm', 'video/3gpp'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

create or replace function private.chat_folder_ok(p_name text)
returns boolean language plpgsql stable security definer set search_path = public as $$
declare v uuid;
begin
  begin v := split_part(p_name, '/', 1)::uuid; exception when others then return false; end;
  return private.is_application_party(v) or private.is_admin();
end;
$$;
drop policy if exists "chat subir" on storage.objects;
create policy "chat subir" on storage.objects for insert to authenticated
  with check (bucket_id = 'chat' and private.chat_folder_ok(name));
drop policy if exists "chat ver" on storage.objects;
create policy "chat ver" on storage.objects for select to authenticated
  using (bucket_id = 'chat' and private.chat_folder_ok(name));

-- -------------------------------------------------------------------------
-- Leídos, favoritos, configuración pública (alias para transferir)
-- -------------------------------------------------------------------------
create table if not exists public.chat_reads (
  application_id uuid not null references public.applications (id) on delete cascade,
  user_id        uuid not null references public.profiles (id) on delete cascade,
  last_read_at   timestamptz not null default now(),
  primary key (application_id, user_id)
);
alter table public.chat_reads enable row level security;
create policy "leidos propios" on public.chat_reads for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create table if not exists public.favorites (
  user_id    uuid not null references public.profiles (id) on delete cascade,
  worker_id  uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (user_id, worker_id),
  check (user_id <> worker_id)
);
alter table public.favorites enable row level security;
create policy "favoritos propios" on public.favorites for all using (user_id = auth.uid()) with check (user_id = auth.uid());

create table if not exists public.app_config (key text primary key, value text not null);
alter table public.app_config enable row level security;
create policy "config lectura" on public.app_config for select using (true);
create policy "config admin" on public.app_config for all using (private.is_admin()) with check (private.is_admin());
insert into public.app_config values
  ('payment_alias', 'A CONFIRMAR'),
  ('payment_holder', 'Solución Ya'),
  ('payment_cbu', '')
on conflict (key) do nothing;

-- -------------------------------------------------------------------------
-- Reservas y publicaciones: columnas nuevas
-- -------------------------------------------------------------------------
alter table public.bookings
  add column if not exists client_reported_paid_at timestamptz,
  add column if not exists diag_outcome text check (diag_outcome in ('yes', 'no'));

-- Una reserva activa por tipo y postulación (si se cancela, se puede volver a reservar)
do $$
declare r record;
begin
  for r in select conname from pg_constraint where conrelid = 'public.bookings'::regclass and contype = 'u'
           and pg_get_constraintdef(oid) like '%application_id%' loop
    execute format('alter table public.bookings drop constraint %I', r.conname);
  end loop;
  for r in select indexname from pg_indexes where schemaname = 'public' and tablename = 'bookings'
           and indexdef like '%UNIQUE%' and indexdef like '%application_id%' loop
    execute format('drop index public.%I', r.indexname);
  end loop;
end $$;
create unique index if not exists bookings_one_active_per_kind on public.bookings (application_id, kind)
  where status not in ('cancelled', 'refunded');

alter table public.posts
  add column if not exists booking_id uuid unique references public.bookings (id) on delete set null,
  add column if not exists done_for   text,
  add column if not exists review_id  uuid references public.reviews (id) on delete set null;

create or replace function private.protect_post_links()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if coalesce(current_setting('app.internal_post', true), '') = 'on' or private.is_admin() then return new; end if;
  if tg_op = 'INSERT' then
    new.booking_id := null; new.done_for := null; new.review_id := null;
  else
    new.booking_id := old.booking_id; new.done_for := old.done_for; new.review_id := old.review_id;
  end if;
  return new;
end;
$$;
revoke execute on function private.protect_post_links() from public, anon, authenticated;
drop trigger if exists posts_protect_links on public.posts;
create trigger posts_protect_links before insert or update on public.posts
  for each row execute function private.protect_post_links();

-- Los campos nuevos de la reserva solo se tocan por las funciones de abajo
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
  if (new.worker_notified_at, new.overdue_flagged_at, new.payment_ref, new.client_reported_paid_at, new.diag_outcome,
      new.scheduled_for, new.dispute_reason, new.kind, new.parent_booking_id)
     is distinct from (old.worker_notified_at, old.overdue_flagged_at, old.payment_ref, old.client_reported_paid_at,
      old.diag_outcome, old.scheduled_for, old.dispute_reason, old.kind, old.parent_booking_id) then
    raise exception 'Ese dato se cambia desde el chat';
  end if;
  if new.status = old.status then
    return new;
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

-- Las reservas ahora se crean solo desde el chat (create_booking)
drop policy if exists "reservas crear" on public.bookings;

-- -------------------------------------------------------------------------
-- Reservar desde el chat
-- -------------------------------------------------------------------------
create or replace function public.create_booking(p_application uuid, p_amount numeric, p_when timestamptz,
                                                 p_kind text default 'job')
returns public.bookings language plpgsql security definer set search_path = public as $$
declare
  a public.applications;
  j public.jobs;
  d public.bookings;
  b public.bookings;
  v_amount numeric := round(p_amount, 2);
begin
  select * into a from public.applications where id = p_application;
  select * into j from public.jobs where id = a.job_id;
  if a.id is null or j.client_id <> auth.uid() then raise exception 'Solo quien publicó el pedido puede reservar'; end if;
  if a.status not in ('pending', 'accepted') then raise exception 'Esta postulación ya no está disponible'; end if;
  if p_when is null or p_when < now() + interval '1 hour' then raise exception 'Elegí una fecha y hora futura'; end if;
  if p_kind not in ('job', 'diagnosis') then raise exception 'Tipo de reserva inválido'; end if;

  if p_kind = 'diagnosis' then
    if a.quote_type <> 'visit' then raise exception 'Este profesional no ofreció visita de diagnóstico'; end if;
    v_amount := a.initial_quote;
  else
    select * into d from public.bookings
     where application_id = a.id and kind = 'diagnosis' and status not in ('cancelled', 'refunded')
     order by created_at desc limit 1;
    if d.id is not null then
      if d.status in ('pending_payment', 'paid') then
        raise exception 'Primero tiene que hacerse la visita de diagnóstico';
      end if;
      if a.visit_credited then v_amount := v_amount - d.amount; end if;
    end if;
  end if;
  if exists (select 1 from public.bookings where application_id = a.id and kind = p_kind
             and status not in ('cancelled', 'refunded')) then
    raise exception 'Este pedido ya tiene una reserva. Para otro trabajo usá "Solicitar un nuevo trabajo"';
  end if;
  if v_amount is null or v_amount < 1000 then
    raise exception 'El precio tiene que ser de al menos $1.000%',
      case when d.id is not null and a.visit_credited then ' (ya descontada la visita)' else '' end;
  end if;

  insert into public.bookings (application_id, job_id, client_id, worker_id, amount, kind, scheduled_for, parent_booking_id)
  values (a.id, j.id, j.client_id, a.worker_id, v_amount, p_kind, p_when, d.id)
  returning * into b;

  if d.id is not null and d.diag_outcome is null then
    perform set_config('app.internal_booking_update', 'on', true);
    update public.bookings set diag_outcome = 'yes',
      status = case when status = 'done_by_worker' then 'released'::public.booking_status else status end
     where id = d.id;
    perform set_config('app.internal_booking_update', 'off', true);
  end if;

  update public.applications set status = 'accepted' where id = a.id and status <> 'accepted';
  update public.jobs set status = 'assigned' where id = j.id and status = 'open';
  return b;
end;
$$;
grant execute on function public.create_booking(uuid, numeric, timestamptz, text) to authenticated;

-- El cliente avisa que ya transfirió la reserva
create or replace function public.report_payment(p_booking uuid)
returns void language plpgsql security definer set search_path = public as $$
declare b public.bookings;
begin
  select * into b from public.bookings where id = p_booking;
  if b.id is null or b.client_id <> auth.uid() then raise exception 'No es tu reserva'; end if;
  if b.status <> 'pending_payment' then raise exception 'Esta reserva ya no espera pago'; end if;
  if b.client_reported_paid_at is not null then return; end if;
  perform set_config('app.internal_booking_update', 'on', true);
  update public.bookings set client_reported_paid_at = now() where id = b.id;
  perform set_config('app.internal_booking_update', 'off', true);
  perform private.admin_event('payment_reported', 'Pago para confirmar',
    format(E'%s dice que transfirió la reserva.\nMonto: %s\nCliente: %s\nProfesional: %s',
      (select title from public.jobs where id = b.job_id), private.money(b.deposit_amount),
      private.person_line(b.client_id, false), private.person_line(b.worker_id, true)),
    'admin.html#reservas', b.id, b.worker_id);
  perform private.chat_post(b.application_id, 'system',
    'El cliente avisó que transfirió la reserva. Te confirmamos apenas nos llegue.', jsonb_build_object('booking_id', b.id));
end;
$$;
grant execute on function public.report_payment(uuid) to authenticated;

alter table public.admin_events drop constraint if exists admin_events_kind_check;
alter table public.admin_events add constraint admin_events_kind_check check (kind in
  ('booking_paid', 'job_done', 'problem', 'cancelled', 'overdue', 'new_worker', 'verification', 'withdrawal', 'payment_reported'));

-- El profesional termina: fotos obligatorias → publicación (salvo visita de diagnóstico)
create or replace function public.complete_booking(p_booking uuid, p_media text[], p_body text default null)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  b public.bookings; j public.jobs; c public.profiles;
  v_prefix text; v_url text; v_post uuid; v_for text;
  v_media text[] := coalesce(p_media, '{}');
begin
  select * into b from public.bookings where id = p_booking for update;
  if b.id is null or b.worker_id <> auth.uid() then raise exception 'No es tu trabajo'; end if;
  if b.status <> 'paid' then raise exception 'Solo podés completar un trabajo reservado y pagado'; end if;
  select * into j from public.jobs where id = b.job_id;
  select * into c from public.profiles where id = b.client_id;
  v_prefix := '%/storage/v1/object/public/media/' || auth.uid()::text || '/%';
  foreach v_url in array v_media loop
    if v_url not like v_prefix then raise exception 'Las fotos tienen que subirse desde la app'; end if;
  end loop;
  if array_length(v_media, 1) > 10 then raise exception 'Máximo 10 fotos'; end if;

  if b.kind = 'job' then
    if coalesce(array_length(v_media, 1), 0) < 1 then
      raise exception 'Subí al menos una foto del trabajo terminado';
    end if;
    v_for := split_part(coalesce(c.full_name, 'Cliente'), ' ', 1)
             || coalesce(' ' || nullif(left(split_part(c.full_name, ' ', 2), 1), '') || '.', '');
    perform set_config('app.internal_post', 'on', true);
    insert into public.posts (author_id, trade_id, body, media_urls, kind, booking_id, done_for)
    values (b.worker_id, j.trade_id, coalesce(nullif(trim(p_body), ''), j.title), v_media, 'work', b.id, v_for)
    returning id into v_post;
    perform set_config('app.internal_post', 'off', true);
  end if;

  perform set_config('app.internal_booking_update', 'on', true);
  update public.bookings set status = 'done_by_worker' where id = b.id;
  perform set_config('app.internal_booking_update', 'off', true);

  if b.kind = 'job' then
    perform private.chat_post(b.application_id, 'job_done', coalesce(nullif(trim(p_body), ''), j.title),
      jsonb_build_object('booking_id', b.id, 'post_id', v_post, 'media', to_jsonb(v_media)));
    perform private.notify(b.client_id, 'review_request', 'Terminaron tu trabajo',
      format('Revisá las fotos de "%s" y calificalo desde el chat.', j.title), 'chat.html?a=' || b.application_id, false);
  else
    perform private.chat_post(b.application_id, 'diag_done', coalesce(nullif(trim(p_body), ''), 'Visita de diagnóstico hecha'),
      jsonb_build_object('booking_id', b.id, 'media', to_jsonb(v_media)));
    perform private.notify(b.client_id, 'job_done', 'Terminó la visita de diagnóstico',
      'Contanos en el chat si pudieron llegar a un diagnóstico y reservá el arreglo.', 'chat.html?a=' || b.application_id, false);
  end if;
  return v_post;
end;
$$;
grant execute on function public.complete_booking(uuid, text[], text) to authenticated;

-- El cliente califica desde el chat: confirma el trabajo (libera) y deja la reseña
create or replace function public.review_booking(p_booking uuid, p_punctuality int, p_cleanliness int, p_price int,
                                                 p_quality int, p_comment text)
returns uuid language plpgsql security definer set search_path = public as $$
declare b public.bookings; r uuid;
begin
  select * into b from public.bookings where id = p_booking for update;
  if b.id is null or b.client_id <> auth.uid() then raise exception 'No es tu reserva'; end if;
  if b.status not in ('done_by_worker', 'released') then raise exception 'Todavía no podés calificar este trabajo'; end if;
  if least(p_punctuality, p_cleanliness, p_price, p_quality) < 1 or greatest(p_punctuality, p_cleanliness, p_price, p_quality) > 5 then
    raise exception 'Calificá cada punto de 1 a 5 estrellas';
  end if;
  if exists (select 1 from public.reviews where booking_id = b.id and reviewer_id = auth.uid()) then
    raise exception 'Ya calificaste este trabajo';
  end if;
  if b.status = 'done_by_worker' then
    perform set_config('app.internal_booking_update', 'on', true);
    update public.bookings set status = 'released' where id = b.id;
    perform set_config('app.internal_booking_update', 'off', true);
  end if;
  insert into public.reviews (booking_id, reviewer_id, punctuality, cleanliness, price, quality, comment)
  values (b.id, auth.uid(), p_punctuality, p_cleanliness, p_price, p_quality, nullif(left(trim(coalesce(p_comment, '')), 1000), ''))
  returning id into r;
  perform set_config('app.internal_post', 'on', true);
  update public.posts set review_id = r where booking_id = b.id;
  perform set_config('app.internal_post', 'off', true);
  perform private.chat_post(b.application_id, 'review', coalesce(nullif(trim(p_comment), ''), ''),
    jsonb_build_object('booking_id', b.id, 'review_id', r,
      'stars', round((p_punctuality + p_cleanliness + p_price + p_quality) / 4.0, 1)));
  return r;
end;
$$;
grant execute on function public.review_booking(uuid, int, int, int, int, text) to authenticated;

-- "Tuve un problema" (cliente) desde el chat
create or replace function public.report_problem(p_booking uuid, p_reason text)
returns void language plpgsql security definer set search_path = public as $$
declare b public.bookings;
begin
  select * into b from public.bookings where id = p_booking for update;
  if b.id is null or b.client_id <> auth.uid() then raise exception 'No es tu reserva'; end if;
  if b.status not in ('paid', 'done_by_worker') then raise exception 'En este momento no se puede abrir un reclamo'; end if;
  if length(trim(coalesce(p_reason, ''))) < 10 then raise exception 'Contanos qué pasó (al menos una frase)'; end if;
  perform set_config('app.internal_booking_update', 'on', true);
  update public.bookings set status = 'disputed', dispute_reason = left(trim(p_reason), 500) where id = b.id;
  perform set_config('app.internal_booking_update', 'off', true);
end;
$$;
grant execute on function public.report_problem(uuid, text) to authenticated;

-- Pregunta del diagnóstico: "No" (el "Sí" se responde reservando el arreglo con create_booking)
create or replace function public.diagnosis_no(p_booking uuid)
returns void language plpgsql security definer set search_path = public as $$
declare b public.bookings;
begin
  select * into b from public.bookings where id = p_booking for update;
  if b.id is null or b.client_id <> auth.uid() or b.kind <> 'diagnosis' then raise exception 'No es tu visita'; end if;
  if b.status not in ('done_by_worker', 'released') or b.diag_outcome is not null then return; end if;
  perform set_config('app.internal_booking_update', 'on', true);
  update public.bookings set diag_outcome = 'no',
    status = case when status = 'done_by_worker' then 'released'::public.booking_status else status end
   where id = b.id;
  perform set_config('app.internal_booking_update', 'off', true);
  perform private.chat_post(b.application_id, 'system',
    'El cliente indicó que no se llegó a un diagnóstico concreto.', jsonb_build_object('booking_id', b.id));
end;
$$;
grant execute on function public.diagnosis_no(uuid) to authenticated;

-- "Solicitar un nuevo trabajo" desde el chat: pedido privado al mismo profesional
create or replace function public.request_new_job(p_application uuid, p_trade text, p_title text, p_description text,
                                                  p_zone text, p_needs_diagnosis boolean default false)
returns uuid language plpgsql security definer set search_path = public as $$
declare a public.applications; j public.jobs; v_job uuid;
begin
  select * into a from public.applications where id = p_application;
  select * into j from public.jobs where id = a.job_id;
  if a.id is null or j.client_id <> auth.uid() then raise exception 'Solo el cliente puede pedir un trabajo nuevo'; end if;
  if length(trim(coalesce(p_title, ''))) < 5 then raise exception 'Contá en pocas palabras qué necesitás'; end if;
  insert into public.jobs (client_id, target_worker_id, trade_id, title, description, zone, needs_diagnosis)
  values (auth.uid(), a.worker_id, p_trade, left(trim(p_title), 90), left(coalesce(p_description, ''), 1200), p_zone,
          coalesce(p_needs_diagnosis, false))
  returning id into v_job;
  perform private.chat_post(a.id, 'job_request', left(trim(p_title), 90),
    jsonb_build_object('job_id', v_job, 'needs_diagnosis', coalesce(p_needs_diagnosis, false)));
  return v_job;
end;
$$;
grant execute on function public.request_new_job(uuid, text, text, text, text, boolean) to authenticated;

-- Tarjetas automáticas en el chat cuando cambia la reserva
create or replace function private.booking_chat_events()
returns trigger language plpgsql security definer set search_path = public as $$
declare m text;
begin
  if tg_op = 'INSERT' then
    perform private.chat_post(new.application_id, 'booking',
      case when new.kind = 'diagnosis' then 'Visita de diagnóstico reservada' else 'Trabajo reservado' end,
      jsonb_build_object('booking_id', new.id));
    return null;
  end if;
  if new.status = old.status then return null; end if;
  m := case
    when new.status = 'paid' then 'Pago de la reserva confirmado. ¡Ya está agendado!'
    when new.status = 'cancelled' then 'La reserva se canceló.'
      || case when coalesce(new.refund_amount, 0) > 0 then ' Le devolvemos ' || private.money(new.refund_amount) || ' al cliente.' else '' end
    when new.status = 'disputed' then 'Se abrió un reclamo. Lo revisa el equipo de Solución Ya y les escribimos.'
    when new.status::text = 'no_show_reported' then 'El cliente avisó que el profesional no se presentó. El profesional tiene 24 h para responder.'
    when new.status = 'released' and old.status <> 'done_by_worker' then 'El trabajo quedó cerrado.'
    when new.status = 'refunded' then 'Se resolvió devolverle la reserva al cliente.'
    else null end;
  if m is not null then
    perform private.chat_post(new.application_id, 'system', m, jsonb_build_object('booking_id', new.id));
  end if;
  return null;
end;
$$;
revoke execute on function private.booking_chat_events() from public, anon, authenticated;
drop trigger if exists bookings_chat_events on public.bookings;
create trigger bookings_chat_events after insert or update on public.bookings
  for each row execute function private.booking_chat_events();

-- Si una reserva se cancela antes de pagarse, el pedido vuelve a estar abierto
create or replace function private.reopen_on_cancel()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'cancelled' and old.status = 'pending_payment'
     and not exists (select 1 from public.bookings where job_id = new.job_id and id <> new.id
                     and status not in ('cancelled', 'refunded')) then
    update public.jobs set status = 'open' where id = new.job_id and status = 'assigned';
  end if;
  return null;
end;
$$;
revoke execute on function private.reopen_on_cancel() from public, anon, authenticated;
drop trigger if exists bookings_reopen on public.bookings;
create trigger bookings_reopen after update on public.bookings
  for each row execute function private.reopen_on_cancel();

-- -------------------------------------------------------------------------
-- Lista de conversaciones con no leídos
-- -------------------------------------------------------------------------
create or replace function public.my_conversations()
returns table (application_id uuid, job_id uuid, job_title text, trade_id text, needs_diagnosis boolean,
               other_id uuid, other_name text, other_avatar text, other_verified boolean, i_am_client boolean,
               app_status text, quote_type text, initial_quote numeric, quote_max numeric,
               last_body text, last_kind text, last_mine boolean, last_at timestamptz, unread int, booking_status text)
language sql stable security definer set search_path = public as $$
  select a.id, j.id, j.title, j.trade_id, j.needs_diagnosis,
         o.id, o.full_name, o.avatar_url, o.verification_status = 'approved', j.client_id = auth.uid(),
         a.status::text, a.quote_type, a.initial_quote, a.quote_max,
         lm.body, lm.kind, lm.sender_id = auth.uid(), coalesce(lm.created_at, a.created_at),
         (select count(*)::int from public.messages m
           where m.application_id = a.id and m.sender_id is distinct from auth.uid()
             and m.created_at > coalesce((select last_read_at from public.chat_reads r
                                          where r.application_id = a.id and r.user_id = auth.uid()), '-infinity')),
         (select b.status::text from public.bookings b where b.application_id = a.id order by b.created_at desc limit 1)
  from public.applications a
  join public.jobs j on j.id = a.job_id
  join public.profiles o on o.id = case when j.client_id = auth.uid() then a.worker_id else j.client_id end
  left join lateral (select m.body, m.kind, m.sender_id, m.created_at from public.messages m
                     where m.application_id = a.id order by m.created_at desc limit 1) lm on true
  where auth.uid() in (a.worker_id, j.client_id) and a.status <> 'withdrawn'
  order by coalesce(lm.created_at, a.created_at) desc
  limit 200;
$$;
grant execute on function public.my_conversations() to authenticated;

create or replace function public.unread_messages()
returns int language sql stable security definer set search_path = public as $$
  select count(*)::int from public.messages m
  join public.applications a on a.id = m.application_id
  join public.jobs j on j.id = a.job_id
  where auth.uid() in (a.worker_id, j.client_id) and m.sender_id is distinct from auth.uid()
    and m.created_at > coalesce((select last_read_at from public.chat_reads r
                                 where r.application_id = a.id and r.user_id = auth.uid()), '-infinity');
$$;
grant execute on function public.unread_messages() to authenticated;

revoke execute on function public.create_booking(uuid, numeric, timestamptz, text), public.report_payment(uuid),
  public.complete_booking(uuid, text[], text), public.review_booking(uuid, int, int, int, int, text),
  public.report_problem(uuid, text), public.diagnosis_no(uuid),
  public.request_new_job(uuid, text, text, text, text, boolean), public.my_conversations(), public.unread_messages()
  from public, anon;

-- Tiempo real para el chat
do $$
begin
  if not exists (select 1 from pg_publication where pubname = 'supabase_realtime') then
    create publication supabase_realtime;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'messages') then
    alter publication supabase_realtime add table public.messages;
  end if;
  if not exists (select 1 from pg_publication_tables where pubname = 'supabase_realtime' and tablename = 'bookings') then
    alter publication supabase_realtime add table public.bookings;
  end if;
end $$;
