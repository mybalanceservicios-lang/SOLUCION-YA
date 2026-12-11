-- Comprobante de transferencia obligatorio para avisar el pago de la reserva.
-- Se guarda en un bucket privado ("receipts") y queda registrado en payment_receipts.
-- Lo ve el cliente que lo subió y el admin (el profesional no: tiene datos bancarios del cliente).

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('receipts', 'receipts', false, 10485760,
        array['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif', 'application/pdf'])
on conflict (id) do update set public = false, file_size_limit = excluded.file_size_limit,
  allowed_mime_types = excluded.allowed_mime_types;

-- Carpeta = id de la reserva
create or replace function private.receipt_folder(p_name text, p_upload boolean)
returns boolean language plpgsql stable security definer set search_path = pg_catalog as $$
declare v uuid;
begin
  begin v := split_part(p_name, '/', 1)::uuid; exception when others then return false; end;
  if private.is_admin() then return true; end if;
  return exists (select 1 from public.bookings b where b.id = v and b.client_id = auth.uid()
                 and (not p_upload or b.status = 'pending_payment'));
end;
$$;
revoke execute on function private.receipt_folder(text, boolean) from public, anon;
grant execute on function private.receipt_folder(text, boolean) to authenticated;

drop policy if exists "comprobantes subir" on storage.objects;
create policy "comprobantes subir" on storage.objects for insert to authenticated
  with check (bucket_id = 'receipts' and private.receipt_folder(name, true));
drop policy if exists "comprobantes ver" on storage.objects;
create policy "comprobantes ver" on storage.objects for select to authenticated
  using (bucket_id = 'receipts' and private.receipt_folder(name, false));

create table if not exists public.payment_receipts (
  id          uuid primary key default gen_random_uuid(),
  booking_id  uuid not null references public.bookings (id) on delete cascade,
  path        text not null unique,
  mime        text,
  uploaded_by uuid not null references public.profiles (id) on delete cascade,
  created_at  timestamptz not null default now()
);
create index if not exists payment_receipts_booking on public.payment_receipts (booking_id, created_at);
alter table public.payment_receipts enable row level security;
drop policy if exists "comprobantes propios o admin" on public.payment_receipts;
create policy "comprobantes propios o admin" on public.payment_receipts for select
  using (uploaded_by = auth.uid() or private.is_admin());
-- Sin insert/update/delete para usuarios: solo por report_payment.

-- report_payment ahora exige el comprobante
drop function if exists public.report_payment(uuid);
create or replace function public.report_payment(p_booking uuid, p_receipt text)
returns void language plpgsql security definer set search_path = public as $$
declare b public.bookings; v_mime text; v_first boolean;
begin
  select * into b from public.bookings where id = p_booking for update;
  if b.id is null or b.client_id <> auth.uid() then raise exception 'No es tu reserva'; end if;
  if b.status <> 'pending_payment' then raise exception 'Esta reserva ya no espera pago'; end if;
  if p_receipt is null or split_part(p_receipt, '/', 1) <> b.id::text then
    raise exception 'Subí el comprobante de la transferencia';
  end if;
  select metadata->>'mimetype' into v_mime from storage.objects
   where bucket_id = 'receipts' and name = p_receipt and owner_id = auth.uid()::text;
  if not found then raise exception 'No encontramos el comprobante. Probá subirlo de nuevo'; end if;
  if exists (select 1 from public.payment_receipts where path = p_receipt) then return; end if;
  if (select count(*) from public.payment_receipts where booking_id = b.id) >= 5 then
    raise exception 'Ya subiste varios comprobantes. Si hay un problema, escribinos';
  end if;

  insert into public.payment_receipts (booking_id, path, mime, uploaded_by) values (b.id, p_receipt, v_mime, auth.uid());
  v_first := b.client_reported_paid_at is null;
  if v_first then
    perform set_config('app.internal_booking_update', 'on', true);
    update public.bookings set client_reported_paid_at = now() where id = b.id;
    perform set_config('app.internal_booking_update', 'off', true);
  end if;
  perform private.admin_event('payment_reported',
    case when v_first then 'Pago para confirmar (con comprobante)' else 'Nuevo comprobante de pago' end,
    format(E'%s: el cliente subió el comprobante de la transferencia.\nMonto: %s\nCliente: %s\nProfesional: %s\nEl comprobante está en el panel, en Reservas por cobrar.',
      (select title from public.jobs where id = b.job_id), private.money(b.deposit_amount),
      private.person_line(b.client_id, false), private.person_line(b.worker_id, true)),
    'admin.html#reservas', b.id, b.worker_id);
  if v_first then
    perform private.chat_post(b.application_id, 'system',
      'El cliente subió el comprobante de la transferencia. Te confirmamos apenas verifiquemos el pago.', jsonb_build_object('booking_id', b.id));
  end if;
end;
$$;
revoke execute on function public.report_payment(uuid, text) from public, anon;
grant execute on function public.report_payment(uuid, text) to authenticated;
