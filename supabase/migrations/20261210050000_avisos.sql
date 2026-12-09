-- Avisos (notificaciones)
-- Se generan solos cuando:
--   * le reservan un trabajo a un profesional (la reserva se paga),
--   * un cliente le manda un pedido directo / "nuevo trabajo" a un profesional,
--   * llega una postulación a un pedido del cliente.
-- Se ven dentro de la app (punto en el ícono de mensajes + lista de avisos).
-- Además quedan en cola para mandar por email (cuando se conecte un servicio de envío)
-- y, para los profesionales, para que el admin los mande por WhatsApp desde el panel.

create table public.notifications (
  id              uuid primary key default gen_random_uuid(),
  user_id         uuid not null references public.profiles (id) on delete cascade,
  kind            text not null check (kind in ('booking_paid', 'direct_job', 'new_application')),
  title           text not null,
  body            text not null default '',
  link            text,
  created_at      timestamptz not null default now(),
  read_at         timestamptz,
  email_status    text not null default 'pending' check (email_status in ('pending', 'sent', 'skipped')),
  whatsapp_status text not null default 'skipped' check (whatsapp_status in ('pending', 'sent', 'skipped'))
);
create index notifications_user_idx on public.notifications (user_id, created_at desc);
create index notifications_whatsapp_idx on public.notifications (created_at) where whatsapp_status = 'pending';

alter table public.notifications enable row level security;
create policy "avisos lectura" on public.notifications for select
  using (user_id = auth.uid() or private.is_admin());
create policy "avisos marcar" on public.notifications for update
  using (user_id = auth.uid() or private.is_admin());
-- Cada uno solo puede marcar sus avisos como leídos; los estados de envío los toca el admin
revoke update on public.notifications from authenticated;
grant update (read_at) on public.notifications to authenticated;
create or replace function public.guard_notification_update()
returns trigger
language plpgsql security definer set search_path = public
as $$
begin
  if auth.uid() is not null and not private.is_admin()
     and (new.email_status, new.whatsapp_status) is distinct from (old.email_status, old.whatsapp_status) then
    raise exception 'No permitido';
  end if;
  return new;
end;
$$;
create trigger notifications_guard before update on public.notifications
  for each row execute function public.guard_notification_update();
-- El admin marca el envío por WhatsApp
grant update (whatsapp_status, email_status) on public.notifications to authenticated;

create or replace function private.notify(p_user uuid, p_kind text, p_title text, p_body text, p_link text, p_whatsapp boolean)
returns void
language sql security definer set search_path = public
as $$
  insert into public.notifications (user_id, kind, title, body, link, whatsapp_status)
  values (p_user, p_kind, p_title, p_body, p_link, case when p_whatsapp then 'pending' else 'skipped' end);
$$;

-- Reserva pagada → aviso al profesional
create or replace function public.notify_booking_paid()
returns trigger
language plpgsql security definer set search_path = public
as $$
declare j public.jobs; c text;
begin
  if new.status = 'paid' and (tg_op = 'INSERT' or old.status <> 'paid') then
    select * into j from public.jobs where id = new.job_id;
    select full_name into c from public.profiles where id = new.client_id;
    perform private.notify(new.worker_id, 'booking_paid',
      case when new.kind = 'diagnosis' then '¡Te reservaron una visita de diagnóstico!' else '¡Te reservaron un trabajo!' end,
      format('%s reservó "%s"%s.', coalesce(split_part(c, ' ', 1), 'Un cliente'), j.title,
             case when new.scheduled_for is not null
                  then ' para el ' || to_char(new.scheduled_for at time zone 'America/Argentina/Buenos_Aires', 'DD/MM "a las" HH24:MI')
                  else '' end),
      'mensajes.html', true);
  end if;
  return new;
end;
$$;
create trigger bookings_notify after insert or update on public.bookings
  for each row execute function public.notify_booking_paid();

-- Pedido directo (o "Solicitar un nuevo trabajo") → aviso al profesional
create or replace function public.notify_direct_job()
returns trigger
language plpgsql security definer set search_path = public
as $$
declare c text;
begin
  if new.target_worker_id is not null then
    select full_name into c from public.profiles where id = new.client_id;
    perform private.notify(new.target_worker_id, 'direct_job', 'Te pidieron un trabajo',
      format('%s te pidió presupuesto: "%s".', coalesce(split_part(c, ' ', 1), 'Un cliente'), new.title),
      'index.html?tab=trabajos', true);
  end if;
  return new;
end;
$$;
create trigger jobs_notify after insert on public.jobs
  for each row execute function public.notify_direct_job();

-- Nueva postulación → aviso al cliente
create or replace function public.notify_new_application()
returns trigger
language plpgsql security definer set search_path = public
as $$
declare j public.jobs; w text;
begin
  select * into j from public.jobs where id = new.job_id;
  select full_name into w from public.profiles where id = new.worker_id;
  perform private.notify(j.client_id, 'new_application', 'Recibiste un presupuesto',
    format('%s se postuló a "%s".', coalesce(w, 'Un profesional'), j.title), 'mensajes.html', false);
  return new;
end;
$$;
create trigger applications_notify after insert on public.applications
  for each row execute function public.notify_new_application();

revoke execute on function public.guard_notification_update() from public, anon, authenticated;
revoke execute on function public.notify_booking_paid() from public, anon, authenticated;
revoke execute on function public.notify_direct_job() from public, anon, authenticated;
revoke execute on function public.notify_new_application() from public, anon, authenticated;
revoke execute on function private.notify(uuid, text, text, text, text, boolean) from public, anon, authenticated;
