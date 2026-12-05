-- Solución Ya: esquema inicial
-- Red social de oficios: perfiles verificados, feed, trabajos, postulaciones,
-- chat con filtro anti-contacto, reservas con pago protegido y reseñas.

create extension if not exists postgis with schema extensions;

-- =========================================================================
-- Tipos
-- =========================================================================
create type public.user_role as enum ('client', 'worker', 'admin');
create type public.verification_status as enum ('none', 'pending', 'approved', 'rejected');
create type public.job_status as enum ('open', 'assigned', 'completed', 'cancelled');
create type public.application_status as enum ('pending', 'accepted', 'rejected', 'withdrawn');
create type public.booking_status as enum (
  'pending_payment',  -- presupuesto aceptado, falta pagar
  'paid',             -- pago retenido
  'done_by_worker',   -- el trabajador marcó terminado (corre la liberación automática)
  'released',         -- plata liberada al trabajador
  'disputed',         -- reclamo abierto, lo resuelve un admin
  'refunded',
  'cancelled'
);

-- =========================================================================
-- Configuración de comisiones (10 % total: 5 % cliente + 5 % trabajador)
-- =========================================================================
create table public.settings (
  key   text primary key,
  value numeric not null
);
insert into public.settings (key, value) values
  ('client_fee_rate', 0.05),
  ('worker_fee_rate', 0.05),
  ('auto_release_hours', 72),
  ('max_materials_advance_rate', 0.5);

-- =========================================================================
-- Oficios
-- =========================================================================
create table public.trades (
  id         text primary key,          -- slug: 'aire-acondicionado'
  name       text not null,
  emoji      text,
  sort_order int not null default 100,
  active     boolean not null default true
);

insert into public.trades (id, name, emoji, sort_order) values
  ('aire-acondicionado', 'Aire acondicionado', '❄️', 1),
  ('electricista',       'Electricista',       '⚡', 2),
  ('piletero',           'Piletero',           '🏊', 3),
  ('plomero',            'Plomero',            '🔧', 4),
  ('heladeras',          'Técnico de heladeras', '🧊', 5),
  ('jardinero',          'Jardinero / parquista', '🌿', 6),
  ('fumigacion',         'Fumigación',         '🦟', 7);

-- =========================================================================
-- Perfiles
-- =========================================================================
create table public.profiles (
  id                  uuid primary key references auth.users (id) on delete cascade,
  role                public.user_role not null default 'client',
  full_name           text not null default '',
  avatar_url          text,
  bio                 text,
  zone                text,                       -- barrio / partido: 'Palermo', 'San Isidro'
  location            extensions.geography (point, 4326),
  service_radius_km   int not null default 15 check (service_radius_km between 1 and 100),
  verification_status public.verification_status not null default 'none',
  is_available_now    boolean not null default false, -- para el modo urgente
  rating_avg          numeric(3, 2) not null default 0,
  rating_count        int not null default 0,
  jobs_completed      int not null default 0,
  is_pro              boolean not null default false,
  created_at          timestamptz not null default now()
);
create index profiles_location_idx on public.profiles using gist (location);
create index profiles_role_idx on public.profiles (role);

-- Datos privados (nunca visibles para otros usuarios)
create table public.private_contacts (
  user_id    uuid primary key references public.profiles (id) on delete cascade,
  phone      text,
  dni_number text
);

create table public.worker_trades (
  worker_id uuid not null references public.profiles (id) on delete cascade,
  trade_id  text not null references public.trades (id),
  primary key (worker_id, trade_id)
);

-- Helpers ------------------------------------------------------------------
create or replace function public.is_admin()
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

create or replace function public.setting(k text)
returns numeric
language sql stable security definer set search_path = public
as $$
  select value from public.settings where key = k;
$$;

-- Crear el perfil automáticamente al registrarse
create or replace function public.handle_new_user()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  insert into public.profiles (id, full_name, role)
  values (
    new.id,
    coalesce(new.raw_user_meta_data ->> 'full_name', ''),
    case when new.raw_user_meta_data ->> 'role' = 'worker' then 'worker'::public.user_role
         else 'client'::public.user_role end
  );
  insert into public.private_contacts (user_id, phone) values (new.id, new.phone);
  return new;
end;
$$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

-- Un usuario no puede cambiarse solo el rol, la verificación ni la reputación
create or replace function public.protect_profile_fields()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  -- Las funciones internas (verificación, reseñas) activan este permiso
  -- solo durante su propia transacción.
  if not public.is_admin() and auth.uid() is not null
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

create trigger profiles_protect_fields
  before update on public.profiles
  for each row execute function public.protect_profile_fields();

-- =========================================================================
-- Verificación de identidad (DNI + selfie)
-- =========================================================================
create table public.verifications (
  id             uuid primary key default gen_random_uuid(),
  worker_id      uuid not null references public.profiles (id) on delete cascade,
  dni_front_path text not null,   -- rutas en el bucket privado 'verifications'
  dni_back_path  text not null,
  selfie_path    text not null,
  status         public.verification_status not null default 'pending',
  provider_ref   text,            -- id del proveedor RENAPER cuando se integre
  notes          text,
  reviewed_by    uuid references public.profiles (id),
  reviewed_at    timestamptz,
  created_at     timestamptz not null default now()
);

-- Al enviar: el perfil pasa a 'pending'. Al revisar (admin): se copia el estado.
create or replace function public.sync_verification_status()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if tg_op = 'UPDATE' and not public.is_admin() and auth.uid() is not null then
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

create trigger verifications_sync
  before insert or update on public.verifications
  for each row execute function public.sync_verification_status();

-- =========================================================================
-- Feed social
-- =========================================================================
create table public.posts (
  id         uuid primary key default gen_random_uuid(),
  author_id  uuid not null references public.profiles (id) on delete cascade,
  trade_id   text references public.trades (id),
  body       text not null default '',
  media_urls text[] not null default '{}',
  kind       text not null default 'work' check (kind in ('work', 'tip', 'promo')),
  created_at timestamptz not null default now()
);
create index posts_created_idx on public.posts (created_at desc);

create table public.post_likes (
  post_id uuid not null references public.posts (id) on delete cascade,
  user_id uuid not null references public.profiles (id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table public.post_comments (
  id         uuid primary key default gen_random_uuid(),
  post_id    uuid not null references public.posts (id) on delete cascade,
  author_id  uuid not null references public.profiles (id) on delete cascade,
  body       text not null,
  created_at timestamptz not null default now()
);

create table public.follows (
  follower_id uuid not null references public.profiles (id) on delete cascade,
  followed_id uuid not null references public.profiles (id) on delete cascade,
  created_at  timestamptz not null default now(),
  primary key (follower_id, followed_id),
  check (follower_id <> followed_id)
);

-- =========================================================================
-- Trabajos publicados y postulaciones
-- =========================================================================
create table public.jobs (
  id              uuid primary key default gen_random_uuid(),
  client_id       uuid not null references public.profiles (id) on delete cascade,
  trade_id        text not null references public.trades (id),
  title           text not null,
  description     text not null default '',
  media_urls      text[] not null default '{}',
  zone            text not null,
  location        extensions.geography (point, 4326),
  desired_date    date,
  budget_estimate numeric(12, 2),
  is_urgent       boolean not null default false,
  status          public.job_status not null default 'open',
  created_at      timestamptz not null default now()
);
create index jobs_open_idx on public.jobs (status, trade_id, created_at desc);
create index jobs_location_idx on public.jobs using gist (location);

create table public.applications (
  id            uuid primary key default gen_random_uuid(),
  job_id        uuid not null references public.jobs (id) on delete cascade,
  worker_id     uuid not null references public.profiles (id) on delete cascade,
  message       text not null default '',
  initial_quote numeric(12, 2) not null check (initial_quote > 0),
  availability  text,
  status        public.application_status not null default 'pending',
  created_at    timestamptz not null default now(),
  unique (job_id, worker_id)
);

-- Solo trabajadores verificados pueden postularse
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
  if not exists (select 1 from public.jobs where id = new.job_id and status = 'open') then
    raise exception 'Este trabajo ya no recibe postulaciones';
  end if;
  return new;
end;
$$;

create trigger applications_check
  before insert on public.applications
  for each row execute function public.check_application_allowed();

-- =========================================================================
-- Chat (una conversación por postulación) con filtro anti-contacto
-- =========================================================================
create table public.messages (
  id             uuid primary key default gen_random_uuid(),
  application_id uuid not null references public.applications (id) on delete cascade,
  sender_id      uuid not null references public.profiles (id) on delete cascade,
  body           text not null default '',
  media_url      text,
  audio_url      text,
  transcript     text,       -- transcripción de la nota de voz (se filtra igual)
  flagged        boolean not null default false,
  created_at     timestamptz not null default now()
);
create index messages_app_idx on public.messages (application_id, created_at);

-- Detecta teléfonos, emails, CBU/CVU/alias, links y redes sociales,
-- incluso escritos con espacios, puntos o en palabras.
create or replace function public.mask_contact_info(input text)
returns text
language plpgsql immutable set search_path = public
as $$
declare
  t text := coalesce(input, '');
begin
  -- emails
  t := regexp_replace(t, '[A-Za-z0-9._%+-]+\s*(@|\(at\)|arroba)\s*[A-Za-z0-9.-]+\s*(\.|punto)\s*[A-Za-z]{2,}', '[contacto oculto]', 'gi');
  -- links y redes
  t := regexp_replace(t, '(https?://\S+|www\.\S+|wa\.me\S*|bit\.ly\S*)', '[link oculto]', 'gi');
  t := regexp_replace(t, '\m(whats?app|wsp|wpp|insta(gram)?|ig|facebook|face|fb|telegram|tiktok)\M\s*[:@]?\s*\S*', '[contacto oculto]', 'gi');
  t := regexp_replace(t, '@[A-Za-z0-9_.]{3,}', '[contacto oculto]', 'g');
  -- CBU / CVU / alias
  t := regexp_replace(t, '\m(cbu|cvu|alias)\M\s*[:=]?\s*\S*', '[dato bancario oculto]', 'gi');
  -- secuencias de 7+ dígitos aunque estén separadas por espacios, puntos o guiones
  t := regexp_replace(t, '\+?\d([\s.\-()]*\d){6,}', '[número oculto]', 'g');
  -- números escritos en palabras (4 o más seguidos)
  t := regexp_replace(t,
    '(\m(cero|uno|una|dos|tres|cuatro|cinco|seis|siete|ocho|nueve|once|doce|quince)\M[\s,.\-]*){4,}',
    '[número oculto]', 'gi');
  return t;
end;
$$;

create or replace function public.filter_message()
returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  masked text;
begin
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

create trigger messages_filter
  before insert or update on public.messages
  for each row execute function public.filter_message();

create or replace function public.is_application_party(app_id uuid)
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (
    select 1 from public.applications a
    join public.jobs j on j.id = a.job_id
    where a.id = app_id and auth.uid() in (a.worker_id, j.client_id)
  );
$$;

-- =========================================================================
-- Reservas con pago protegido
-- =========================================================================
create table public.bookings (
  id                uuid primary key default gen_random_uuid(),
  job_id            uuid not null references public.jobs (id),
  application_id    uuid not null unique references public.applications (id),
  client_id         uuid not null references public.profiles (id),
  worker_id         uuid not null references public.profiles (id),
  amount            numeric(12, 2) not null check (amount > 0),   -- precio del trabajo
  materials_advance numeric(12, 2) not null default 0 check (materials_advance >= 0),
  client_fee        numeric(12, 2) not null default 0,            -- 5 % que paga el cliente
  worker_fee        numeric(12, 2) not null default 0,            -- 5 % que se le descuenta al trabajador
  client_total      numeric(12, 2) generated always as (amount + client_fee) stored,
  worker_payout     numeric(12, 2) generated always as (amount - worker_fee) stored,
  status            public.booking_status not null default 'pending_payment',
  scheduled_for     timestamptz,
  done_at           timestamptz,
  auto_release_at   timestamptz,
  released_at       timestamptz,
  dispute_reason    text,
  created_at        timestamptz not null default now()
);

create or replace function public.prepare_booking()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if tg_op = 'INSERT' then
    new.status := 'pending_payment';
  end if;
  if new.materials_advance > new.amount * public.setting('max_materials_advance_rate') then
    raise exception 'El anticipo de materiales supera el máximo permitido';
  end if;
  new.client_fee := round(new.amount * public.setting('client_fee_rate'), 2);
  new.worker_fee := round(new.amount * public.setting('worker_fee_rate'), 2);
  if new.status = 'done_by_worker' and (tg_op = 'INSERT' or old.status <> 'done_by_worker') then
    new.done_at := now();
    new.auto_release_at := now() + make_interval(hours => public.setting('auto_release_hours')::int);
  end if;
  return new;
end;
$$;

create trigger bookings_prepare
  before insert or update on public.bookings
  for each row execute function public.prepare_booking();

-- Transiciones de estado permitidas a cada parte (el pago y la liberación
-- los hace el backend con la service role, nunca el cliente de la app).
create or replace function public.guard_booking_transition()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if auth.uid() is null or public.is_admin() then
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

create trigger bookings_guard
  before update on public.bookings
  for each row execute function public.guard_booking_transition();

create table public.payments (
  id                  uuid primary key default gen_random_uuid(),
  booking_id          uuid not null references public.bookings (id),
  provider            text not null default 'mercadopago',
  provider_payment_id text,
  kind                text not null default 'full' check (kind in ('full', 'materials', 'extra', 'refund')),
  amount              numeric(12, 2) not null,
  status              text not null,
  raw                 jsonb,
  created_at          timestamptz not null default now()
);

-- =========================================================================
-- Reseñas (solo de trabajos pagados por la app)
-- =========================================================================
create table public.reviews (
  id          uuid primary key default gen_random_uuid(),
  booking_id  uuid not null references public.bookings (id),
  reviewer_id uuid not null references public.profiles (id),
  reviewee_id uuid not null references public.profiles (id),
  punctuality smallint not null check (punctuality between 1 and 5),
  cleanliness smallint not null check (cleanliness between 1 and 5),
  price       smallint not null check (price between 1 and 5),
  quality     smallint not null check (quality between 1 and 5),
  comment     text,
  reply       text,          -- respuesta pública del calificado
  created_at  timestamptz not null default now(),
  unique (booking_id, reviewer_id)
);

create or replace function public.check_review_allowed()
returns trigger
language plpgsql security definer set search_path = public
as $$
declare
  b public.bookings;
begin
  select * into b from public.bookings where id = new.booking_id;
  if b.id is null or b.status <> 'released' then
    raise exception 'Solo se puede calificar un trabajo terminado y pagado por la app';
  end if;
  if new.reviewer_id = b.client_id then
    new.reviewee_id := b.worker_id;
  elsif new.reviewer_id = b.worker_id then
    new.reviewee_id := b.client_id;
  else
    raise exception 'No participaste en este trabajo';
  end if;
  new.reply := null;
  return new;
end;
$$;

create trigger reviews_check
  before insert on public.reviews
  for each row execute function public.check_review_allowed();

-- El calificado solo puede escribir su respuesta; el resto no se edita
create or replace function public.guard_review_update()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if public.is_admin() or auth.uid() is null then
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

create trigger reviews_guard
  before update on public.reviews
  for each row execute function public.guard_review_update();

create or replace function public.refresh_rating()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  perform set_config('app.internal_profile_update', 'on', true);
  update public.profiles p set
    rating_avg = coalesce((
      select round(avg((r.punctuality + r.cleanliness + r.price + r.quality) / 4.0), 2)
      from public.reviews r where r.reviewee_id = p.id), 0),
    rating_count = (select count(*) from public.reviews r where r.reviewee_id = p.id)
  where p.id = new.reviewee_id;
  perform set_config('app.internal_profile_update', 'off', true);
  return new;
end;
$$;

create trigger reviews_refresh_rating
  after insert on public.reviews
  for each row execute function public.refresh_rating();

-- Cuenta trabajos completados al liberar el pago
create or replace function public.count_completed_job()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if new.status = 'released' and old.status <> 'released' then
    new.released_at := now();
    perform set_config('app.internal_profile_update', 'on', true);
    update public.profiles set jobs_completed = jobs_completed + 1 where id = new.worker_id;
    perform set_config('app.internal_profile_update', 'off', true);
    update public.jobs set status = 'completed' where id = new.job_id;
  end if;
  return new;
end;
$$;

create trigger bookings_count_completed
  before update on public.bookings
  for each row execute function public.count_completed_job();

-- =========================================================================
-- Lista de espera de trabajadores (landing)
-- =========================================================================
create table public.worker_waitlist (
  id         uuid primary key default gen_random_uuid(),
  full_name  text not null check (char_length(full_name) between 2 and 120),
  whatsapp   text not null check (char_length(whatsapp) between 8 and 30),
  trade      text not null check (char_length(trade) between 2 and 60),
  zone       text not null check (char_length(zone) between 2 and 80),
  source     text,
  created_at timestamptz not null default now()
);

-- =========================================================================
-- Row Level Security
-- =========================================================================
alter table public.settings         enable row level security;
alter table public.trades           enable row level security;
alter table public.profiles         enable row level security;
alter table public.private_contacts enable row level security;
alter table public.worker_trades    enable row level security;
alter table public.verifications    enable row level security;
alter table public.posts            enable row level security;
alter table public.post_likes       enable row level security;
alter table public.post_comments    enable row level security;
alter table public.follows          enable row level security;
alter table public.jobs             enable row level security;
alter table public.applications     enable row level security;
alter table public.messages         enable row level security;
alter table public.bookings         enable row level security;
alter table public.payments         enable row level security;
alter table public.reviews          enable row level security;
alter table public.worker_waitlist  enable row level security;

-- settings y oficios: lectura pública
create policy "settings lectura" on public.settings for select using (true);
create policy "oficios lectura"  on public.trades   for select using (true);
create policy "oficios admin"    on public.trades   for all using (public.is_admin()) with check (public.is_admin());

-- perfiles: públicos (sin datos de contacto, que están en private_contacts)
create policy "perfiles lectura" on public.profiles for select using (true);
create policy "perfil propio"    on public.profiles for update using (id = auth.uid() or public.is_admin());

create policy "contacto propio"  on public.private_contacts for select using (user_id = auth.uid() or public.is_admin());
create policy "contacto editar"  on public.private_contacts for update using (user_id = auth.uid());

create policy "oficios del trabajador lectura" on public.worker_trades for select using (true);
create policy "oficios del trabajador editar"  on public.worker_trades for all
  using (worker_id = auth.uid()) with check (worker_id = auth.uid());

-- verificaciones: solo el propio trabajador y admins
create policy "verificacion ver"    on public.verifications for select using (worker_id = auth.uid() or public.is_admin());
create policy "verificacion enviar" on public.verifications for insert with check (worker_id = auth.uid());
create policy "verificacion revisar" on public.verifications for update using (public.is_admin());

-- feed
create policy "posts lectura"  on public.posts for select using (true);
create policy "posts crear"    on public.posts for insert with check (author_id = auth.uid());
create policy "posts editar"   on public.posts for update using (author_id = auth.uid());
create policy "posts borrar"   on public.posts for delete using (author_id = auth.uid() or public.is_admin());

create policy "likes lectura"  on public.post_likes for select using (true);
create policy "likes dar"      on public.post_likes for insert with check (user_id = auth.uid());
create policy "likes quitar"   on public.post_likes for delete using (user_id = auth.uid());

create policy "comentarios lectura" on public.post_comments for select using (true);
create policy "comentarios crear"   on public.post_comments for insert with check (author_id = auth.uid());
create policy "comentarios borrar"  on public.post_comments for delete using (author_id = auth.uid() or public.is_admin());

create policy "follows lectura" on public.follows for select using (true);
create policy "follows seguir"  on public.follows for insert with check (follower_id = auth.uid());
create policy "follows dejar"   on public.follows for delete using (follower_id = auth.uid());

-- Helpers sin RLS para evitar recursión entre las políticas de jobs y applications
create or replace function public.is_job_owner(p_job_id uuid)
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (select 1 from public.jobs where id = p_job_id and client_id = auth.uid());
$$;

create or replace function public.has_applied(p_job_id uuid)
returns boolean
language sql stable security definer set search_path = public
as $$
  select exists (select 1 from public.applications where job_id = p_job_id and worker_id = auth.uid());
$$;

-- trabajos: los abiertos se ven en el feed; los propios siempre
create policy "trabajos lectura" on public.jobs for select
  using (status = 'open' or client_id = auth.uid() or public.is_admin()
         or public.has_applied(id));
create policy "trabajos crear"   on public.jobs for insert with check (client_id = auth.uid());
create policy "trabajos editar"  on public.jobs for update using (client_id = auth.uid());

-- postulaciones: las ve el trabajador que se postuló y el cliente dueño del trabajo
create policy "postulaciones lectura" on public.applications for select
  using (worker_id = auth.uid() or public.is_admin() or public.is_job_owner(job_id));
create policy "postulaciones crear" on public.applications for insert with check (worker_id = auth.uid());
create policy "postulaciones editar" on public.applications for update
  using (worker_id = auth.uid() or public.is_job_owner(job_id));

-- mensajes: solo las dos partes
create policy "mensajes lectura" on public.messages for select
  using (public.is_application_party(application_id) or public.is_admin());
create policy "mensajes enviar" on public.messages for insert
  with check (sender_id = auth.uid() and public.is_application_party(application_id));

-- reservas: las dos partes; las crea el cliente al aceptar un presupuesto
create policy "reservas lectura" on public.bookings for select
  using (auth.uid() in (client_id, worker_id) or public.is_admin());
create policy "reservas crear" on public.bookings for insert
  with check (client_id = auth.uid() and exists (
    select 1 from public.applications a join public.jobs j on j.id = a.job_id
    where a.id = application_id and a.worker_id = bookings.worker_id
      and j.id = bookings.job_id and j.client_id = auth.uid()));
create policy "reservas actualizar" on public.bookings for update
  using (auth.uid() in (client_id, worker_id) or public.is_admin());

-- pagos: solo lectura para las partes; escribe solo el backend (service role)
create policy "pagos lectura" on public.payments for select
  using (public.is_admin() or exists (
    select 1 from public.bookings b where b.id = booking_id and auth.uid() in (b.client_id, b.worker_id)));

-- reseñas: públicas
create policy "resenas lectura"   on public.reviews for select using (true);
create policy "resenas crear"     on public.reviews for insert with check (reviewer_id = auth.uid());
create policy "resenas responder" on public.reviews for update using (reviewee_id = auth.uid() or public.is_admin());

-- lista de espera: cualquiera se anota, solo admins leen
create policy "waitlist anotarse" on public.worker_waitlist for insert to anon, authenticated with check (true);
create policy "waitlist admin"    on public.worker_waitlist for select using (public.is_admin());

-- =========================================================================
-- Storage
-- =========================================================================
insert into storage.buckets (id, name, public) values
  ('media', 'media', true),
  ('verifications', 'verifications', false)
on conflict (id) do nothing;

-- Cada usuario sube a una carpeta con su id: '<uid>/archivo.jpg'
create policy "media lectura" on storage.objects for select using (bucket_id = 'media');
create policy "media subir"   on storage.objects for insert to authenticated
  with check (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "media borrar"  on storage.objects for delete to authenticated
  using (bucket_id = 'media' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "verificaciones subir" on storage.objects for insert to authenticated
  with check (bucket_id = 'verifications' and (storage.foldername(name))[1] = auth.uid()::text);
create policy "verificaciones ver" on storage.objects for select to authenticated
  using (bucket_id = 'verifications'
         and ((storage.foldername(name))[1] = auth.uid()::text or public.is_admin()));

-- Funciones internas: no exponer por la API
revoke execute on function public.handle_new_user() from public, anon, authenticated;
