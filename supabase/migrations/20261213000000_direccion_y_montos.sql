-- Dirección privada del trabajo (se libera al profesional cuando la reserva está paga)
-- y lectura automática del chat: montos y fechas que se mencionan, para avisar si la
-- reserva queda por menos de lo que hablaron (comisiones) o en otra fecha.

-- -------------------------------------------------------------------------
-- 1. Dirección del trabajo
-- -------------------------------------------------------------------------
create table if not exists public.job_addresses (
  job_id          uuid primary key references public.jobs (id) on delete cascade,
  street          text not null check (length(trim(street)) between 3 and 120),
  unit            text check (unit is null or length(unit) <= 40),
  between_streets text check (between_streets is null or length(between_streets) <= 120),
  notes           text check (notes is null or length(notes) <= 300),
  updated_at      timestamptz not null default now()
);
alter table public.job_addresses enable row level security;

-- El profesional la ve solo con una reserva paga (o posterior) de ese trabajo
create or replace function private.can_see_address(p_job uuid)
returns boolean language sql stable security definer set search_path = pg_catalog as $$
  select exists (select 1 from public.bookings b
                  where b.job_id = p_job and b.worker_id = auth.uid()
                    and b.status::text in ('paid', 'done_by_worker', 'released', 'disputed', 'no_show_reported'));
$$;
revoke execute on function private.can_see_address(uuid) from public, anon;
grant execute on function private.can_see_address(uuid) to authenticated;

drop policy if exists "direccion ver" on public.job_addresses;
create policy "direccion ver" on public.job_addresses for select
  using (private.is_job_owner(job_id) or private.is_admin() or private.can_see_address(job_id));
drop policy if exists "direccion cargar" on public.job_addresses;
create policy "direccion cargar" on public.job_addresses for insert with check (private.is_job_owner(job_id));
drop policy if exists "direccion editar" on public.job_addresses;
create policy "direccion editar" on public.job_addresses for update
  using (private.is_job_owner(job_id)) with check (private.is_job_owner(job_id));

alter table public.messages drop constraint if exists messages_kind_check;
alter table public.messages add constraint messages_kind_check check (kind in
  ('text', 'media', 'system', 'booking', 'job_done', 'diag_done', 'review', 'job_request', 'address'));

-- Publica la dirección en el chat (si cambió desde la última vez)
create or replace function private.post_address(p_app uuid, p_job uuid)
returns void language plpgsql security definer set search_path = public as $$
declare a public.job_addresses; v_meta jsonb; v_last jsonb; v_txt text;
begin
  select * into a from public.job_addresses where job_id = p_job;
  if a.job_id is null then
    perform private.chat_post(p_app, 'system',
      'Falta la dirección del trabajo: el cliente la tiene que cargar desde el chat.', '{}'::jsonb);
    return;
  end if;
  v_meta := jsonb_strip_nulls(jsonb_build_object('street', a.street, 'unit', nullif(trim(a.unit), ''),
    'between', nullif(trim(a.between_streets), ''), 'notes', nullif(trim(a.notes), '')));
  select meta into v_last from public.messages where application_id = p_app and kind = 'address'
   order by created_at desc limit 1;
  if v_last is not distinct from v_meta then return; end if;
  v_txt := a.street || coalesce(', ' || nullif(trim(a.unit), ''), '');
  perform private.chat_post(p_app, 'address', v_txt, v_meta);
end;
$$;
revoke execute on function private.post_address(uuid, uuid) from public, anon, authenticated;

create or replace function private.address_on_paid()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'paid' and old.status is distinct from new.status then
    perform private.post_address(new.application_id, new.job_id);
  end if;
  return new;
end;
$$;
drop trigger if exists bookings_address on public.bookings;
create trigger bookings_address after update of status on public.bookings
  for each row execute function private.address_on_paid();

create or replace function private.address_changed()
returns trigger language plpgsql security definer set search_path = public as $$
declare r record;
begin
  for r in select distinct b.application_id from public.bookings b
            where b.job_id = new.job_id and b.status::text in ('paid', 'done_by_worker', 'disputed', 'no_show_reported') loop
    perform private.post_address(r.application_id, new.job_id);
  end loop;
  return null;
end;
$$;
drop trigger if exists job_addresses_changed on public.job_addresses;
create trigger job_addresses_changed after insert or update on public.job_addresses
  for each row execute function private.address_changed();

-- -------------------------------------------------------------------------
-- 2. Lectura de montos y fechas en el chat (reglas)
-- -------------------------------------------------------------------------
-- "95 mil", "95k", "95 lucas", "$95.000", "$ 95000", "1,5 palos", "lo dejo en 95000"
create or replace function private.parse_money(p_num text, p_suffix text)
returns numeric language plpgsql immutable set search_path = pg_catalog as $$
declare n text := p_num; v numeric; mult numeric := 1;
begin
  if p_suffix ~ '^(mil|k|lucas|luquitas)$' then mult := 1000;
  elsif p_suffix ~ '^(palo|palos|millon|millones|millón)$' then mult := 1000000; end if;
  if n ~ '^\d{1,3}([.,]\d{3})+$' then n := regexp_replace(n, '[.,]', '', 'g');
  else n := replace(n, ',', '.'); end if;
  begin v := n::numeric * mult; exception when others then return null; end;
  if v < 1000 or v > 100000000 then return null; end if;
  return round(v);
end;
$$;

create or replace function private.extract_amounts(p_text text)
returns numeric[] language plpgsql immutable set search_path = pg_catalog as $$
declare
  s text := ' ' || lower(coalesce(p_text, '')) || ' ';
  m text[]; v numeric; out numeric[] := '{}';
  suf constant text := '(mil|k|lucas|luquitas|palos?|millones|millon|millón)';
begin
  -- con signo $ (y sufijo opcional)
  for m in select regexp_matches(s, '\$\s*(\d{1,3}(?:[.,]\d{3})+|\d+(?:[.,]\d+)?)\s*' || suf || '?\M', 'g') loop
    v := private.parse_money(m[1], m[2]); if v is not null then out := out || v; end if;
  end loop;
  -- con sufijo, sin $
  for m in select regexp_matches(s, '(?<![\d$.,])(\d+(?:[.,]\d+)?)\s*' || suf || '\M', 'g') loop
    v := private.parse_money(m[1], m[2]); if v is not null then out := out || v; end if;
  end loop;
  -- con separador de miles, sin $ ni sufijo: 95.000
  for m in select regexp_matches(s, '(?<![\d$.,])(?<!\$ )(\d{1,3}(?:\.\d{3})+)(?![\d.,])(?!\s*' || suf || '\M)', 'g') loop
    v := private.parse_money(m[1], null); if v is not null then out := out || v; end if;
  end loop;
  -- número suelto después de una palabra de precio: "te lo dejo en 95000", "sale 80000"
  for m in select regexp_matches(s,
      '\m(?:por|en|sale|salen|saldria|saldría|cobro|cobra|cobrar|cobrarte|precio|total|son|queda|quedaria|quedaría|dejamos|dejo|dejás|presupuesto|pago|pagas|pagás|cuesta|vale|seria|sería|arreglamos|arreglo)\s+(?:de\s+|unos\s+|los\s+|como\s+|a\s+)?(\d{4,8})(?![\d.,])(?!\s*' || suf || '\M)', 'g') loop
    v := private.parse_money(m[1], null);
    if v is not null and not (v between 1900 and 2100) then out := out || v; end if;
  end loop;
  return (select coalesce(array_agg(distinct x order by x), '{}') from unnest(out) x);
end;
$$;

-- "hoy", "mañana", "pasado mañana", "el jueves", "11/12", "11/12/26"
create or replace function private.extract_dates(p_text text, p_ref timestamptz)
returns date[] language plpgsql stable set search_path = pg_catalog as $$
declare
  s text := ' ' || lower(coalesce(p_text, '')) || ' ';
  ref date := (p_ref at time zone 'America/Argentina/Buenos_Aires')::date;
  out date[] := '{}'; m text[]; d date; y int; wd int; target int;
  names constant text[] := array['domingo', 'lunes', 'martes', 'miercoles', 'jueves', 'viernes', 'sabado'];
begin
  s := translate(s, 'áéíóúñ', 'aeioun');
  -- fechas exactas (11/12): si hay, mandan
  for m in select regexp_matches(s, '(?<![\d/])(\d{1,2})/(\d{1,2})(?:/(\d{2,4}))?(?![\d/])', 'g') loop
    begin
      y := coalesce(nullif(m[3], '')::int, extract(year from ref)::int);
      if y < 100 then y := y + 2000; end if;
      d := make_date(y, m[2]::int, m[1]::int);
      if m[3] is null and d < ref - 7 then d := (d + interval '1 year')::date; end if;
      out := out || d;
    exception when others then null;
    end;
  end loop;
  if cardinality(out) > 0 then
    return (select array_agg(distinct x order by x) from unnest(out) x);
  end if;
  if s ~ '\mhoy\M' then out := out || ref; end if;
  if s ~ '\mpasado manana\M' then out := out || (ref + 2);
  elsif s ~ '(?<!la )\mmanana\M' then out := out || (ref + 1); end if;  -- "a la mañana" no cuenta
  for wd in 1..7 loop
    if s ~ ('\m' || names[wd] || '\M') then
      target := wd - 1;
      d := ref + (((target - extract(dow from ref)::int) + 7) % 7);
      if d = ref then d := ref + 7; end if;
      out := out || d;
    end if;
  end loop;
  return (select coalesce(array_agg(distinct x order by x), '{}') from unnest(out) x);
end;
$$;

-- El filtro del chat ahora también anota montos y fechas que se mencionan
create or replace function public.filter_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare masked text; v_am numeric[]; v_dt date[];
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
    if new.kind = 'text' then
      v_am := private.extract_amounts(new.body);
      v_dt := private.extract_dates(new.body, coalesce(new.created_at, now()));
      if cardinality(v_am) > 0 then new.meta := new.meta || jsonb_build_object('amounts', to_jsonb(v_am)); end if;
      if cardinality(v_dt) > 0 then new.meta := new.meta || jsonb_build_object('dates', to_jsonb(v_dt)); end if;
    end if;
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

-- Resumen de lo hablado: último monto (el mayor del último mensaje con montos), mayor monto, últimas fechas
create or replace function private.chat_hints(p_app uuid)
returns jsonb language plpgsql stable security definer set search_path = public as $$
declare v_last jsonb; v_last_at timestamptz; v_max numeric; v_dates jsonb; v_app text;
begin
  select meta->'amounts', created_at into v_last, v_last_at from public.messages
   where application_id = p_app and kind = 'text' and meta ? 'amounts'
   order by created_at desc limit 1;
  select max(x::numeric) into v_max from public.messages m, jsonb_array_elements_text(m.meta->'amounts') x
   where m.application_id = p_app and m.kind = 'text';
  select message into v_app from public.applications where id = p_app;
  if v_last is null and cardinality(private.extract_amounts(v_app)) > 0 then
    v_last := to_jsonb(private.extract_amounts(v_app));
    v_max := greatest(coalesce(v_max, 0), (select max(x) from unnest(private.extract_amounts(v_app)) x));
  end if;
  select meta->'dates' into v_dates from public.messages
   where application_id = p_app and kind = 'text' and meta ? 'dates'
   order by created_at desc limit 1;
  return jsonb_strip_nulls(jsonb_build_object(
    'last_amount', (select max(x::numeric) from jsonb_array_elements_text(v_last) x),
    'last_amount_at', v_last_at,
    'max_amount', nullif(v_max, 0),
    'last_dates', v_dates));
end;
$$;
revoke execute on function private.chat_hints(uuid) from public, anon, authenticated;

create or replace function public.chat_price_hints(p_application uuid)
returns jsonb language plpgsql stable security definer set search_path = public as $$
begin
  if not (private.is_application_party(p_application) or private.is_admin()) then
    raise exception 'No tenés acceso a esta conversación';
  end if;
  return private.chat_hints(p_application);
end;
$$;
revoke execute on function public.chat_price_hints(uuid) from public, anon;
grant execute on function public.chat_price_hints(uuid) to authenticated;

-- -------------------------------------------------------------------------
-- 3. Control al reservar
-- -------------------------------------------------------------------------
alter table public.bookings
  add column if not exists price_flag text,
  add column if not exists chat_amount_hint numeric;

alter table public.admin_events drop constraint if exists admin_events_kind_check;
alter table public.admin_events add constraint admin_events_kind_check check (kind in
  ('booking_paid', 'job_done', 'problem', 'cancelled', 'overdue', 'new_worker', 'verification', 'withdrawal',
   'payment_reported', 'price_flag'));

create or replace function private.booking_price_check()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  h jsonb; v_last numeric; v_max numeric; v_dates date[]; v_day date;
  v_flags text[] := '{}'; v_chat text := ''; v_admin text := ''; v_title text;
begin
  if new.kind <> 'job' then return null; end if;
  h := private.chat_hints(new.application_id);
  v_last := (h->>'last_amount')::numeric;
  v_max := (h->>'max_amount')::numeric;
  select coalesce(array_agg(x::date), '{}') into v_dates from jsonb_array_elements_text(coalesce(h->'last_dates', '[]'::jsonb)) x;
  v_day := (new.scheduled_for at time zone 'America/Argentina/Buenos_Aires')::date;

  if v_last is not null and new.amount < v_last * 0.98 then
    v_flags := v_flags || 'precio_menor'::text;
    v_chat := format('En el chat hablaron de %s y la reserva quedó por %s. ', private.money(v_last), private.money(new.amount));
    v_admin := format(E'En el chat hablaron de %s y se reservó por %s.\n', private.money(v_last), private.money(new.amount));
  elsif v_max is not null and new.amount < v_max * 0.6 then
    v_flags := v_flags || 'precio_revisar'::text;
    v_admin := format(E'En el chat se mencionó %s y se reservó por %s (revisar: puede ser otro concepto).\n',
      private.money(v_max), private.money(new.amount));
  end if;
  if cardinality(v_dates) > 0 and new.scheduled_for is not null and not (v_day = any (v_dates)) then
    v_flags := v_flags || 'fecha_distinta'::text;
    v_chat := v_chat || format('En el chat mencionaron el %s y la reserva quedó para el %s. ',
      to_char(v_dates[cardinality(v_dates)], 'DD/MM'), to_char(v_day, 'DD/MM'));
    v_admin := v_admin || format(E'En el chat mencionaron el %s y se reservó para el %s.\n',
      to_char(v_dates[cardinality(v_dates)], 'DD/MM'), to_char(v_day, 'DD/MM'));
  end if;
  if cardinality(v_flags) = 0 then return null; end if;

  perform set_config('app.internal_booking_update', 'on', true);
  update public.bookings set price_flag = array_to_string(v_flags, ','), chat_amount_hint = v_last where id = new.id;
  perform set_config('app.internal_booking_update', 'off', true);

  if v_chat <> '' then
    perform private.chat_post(new.application_id, 'system',
      'Ojo: ' || lower(left(v_chat, 1)) || substr(v_chat, 2) || 'Si no es lo que acordaron, cancelen y reserven de nuevo con los datos correctos. La garantía y la devolución cubren solo lo reservado por la app.',
      jsonb_build_object('booking_id', new.id));
  end if;
  v_title := case when 'precio_menor' = any (v_flags) then 'Posible precio rebajado'
                  when 'precio_revisar' = any (v_flags) then 'Revisar precio de la reserva'
                  else 'Fecha distinta a la del chat' end;
  perform private.admin_event('price_flag', v_title,
    format(E'%s\n%sCliente: %s\nProfesional: %s', (select title from public.jobs where id = new.job_id), v_admin,
      private.person_line(new.client_id, false), private.person_line(new.worker_id, true)),
    'chat.html?a=' || new.application_id, new.id, new.worker_id);
  return null;
end;
$$;
drop trigger if exists bookings_price_check on public.bookings;
create trigger bookings_price_check after insert on public.bookings
  for each row execute function private.booking_price_check();

-- Los usuarios no pueden tocar las marcas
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
      new.scheduled_for, new.dispute_reason, new.kind, new.parent_booking_id, new.price_flag, new.chat_amount_hint)
     is distinct from (old.worker_notified_at, old.overdue_flagged_at, old.payment_ref, old.client_reported_paid_at,
      old.diag_outcome, old.scheduled_for, old.dispute_reason, old.kind, old.parent_booking_id, old.price_flag,
      old.chat_amount_hint) then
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
