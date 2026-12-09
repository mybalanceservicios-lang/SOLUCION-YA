-- Registro y perfiles: datos privados extra, experiencia, onboarding
-- y reglas anti cuentas duplicadas.

-- Datos privados (solo los ve el dueño y los admins)
alter table public.private_contacts
  add column if not exists birth_date        date,
  add column if not exists terms_accepted_at timestamptz;

-- Un DNI = una sola cuenta
create unique index if not exists private_contacts_dni_unique
  on public.private_contacts (dni_number) where dni_number is not null;

alter table public.private_contacts
  add constraint private_contacts_dni_format
  check (dni_number is null or dni_number ~ '^[0-9]{7,8}$');

alter table public.private_contacts
  add constraint private_contacts_adult
  check (birth_date is null or birth_date <= (terms_accepted_at::date - interval '18 years'));

-- Por si la fila no se creó con el trigger
create policy "contacto crear" on public.private_contacts
  for insert with check (user_id = auth.uid());

-- Perfil público
alter table public.profiles
  add column if not exists years_experience int check (years_experience between 0 and 70),
  add column if not exists cover_url        text,
  add column if not exists onboarding_done  boolean not null default false;

alter table public.profiles
  add constraint profiles_name_length check (char_length(full_name) <= 80),
  add constraint profiles_bio_length  check (bio is null or char_length(bio) <= 600);

-- Una sola verificación pendiente por trabajador
create unique index if not exists verifications_one_pending
  on public.verifications (worker_id) where status = 'pending';

-- Límites de contenido en publicaciones
alter table public.posts
  add constraint posts_body_length check (char_length(body) <= 2000),
  add constraint posts_media_count check (coalesce(array_length(media_urls, 1), 0) <= 6);

-- Pedidos dirigidos: el cliente le pide presupuesto a un profesional puntual
-- desde su perfil. Solo lo ven el cliente y ese profesional.
alter table public.jobs
  add column if not exists target_worker_id uuid references public.profiles (id) on delete set null;

drop policy if exists "trabajos lectura" on public.jobs;
create policy "trabajos lectura" on public.jobs for select
  using ((status = 'open' and (target_worker_id is null or target_worker_id = auth.uid()))
         or client_id = auth.uid() or private.is_admin() or private.has_applied(id));
