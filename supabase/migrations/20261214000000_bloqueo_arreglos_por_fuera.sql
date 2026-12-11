-- Bloqueo de mensajes que insinúan arreglar por fuera de la app o pasar el contacto.
-- El mensaje se reemplaza por un aviso (lo ven los dos), el texto original queda guardado
-- solo para el admin en chat_flags y al admin le llega un aviso (agrupado por conversación).
-- Ojo: pagar el resto en efectivo es parte del modelo (85 % en mano), así que "efectivo" NO se bloquea.

create table if not exists public.chat_flags (
  id             uuid primary key default gen_random_uuid(),
  message_id     uuid not null,
  application_id uuid not null references public.applications (id) on delete cascade,
  sender_id      uuid references public.profiles (id) on delete set null,
  reason         text not null check (reason in ('fuera_de_la_app', 'contacto')),
  original       text not null,
  created_at     timestamptz not null default now()
);
create index if not exists chat_flags_sender on public.chat_flags (sender_id, created_at);
create index if not exists chat_flags_message on public.chat_flags (message_id);
alter table public.chat_flags enable row level security;
drop policy if exists "banderas solo admin" on public.chat_flags;
create policy "banderas solo admin" on public.chat_flags for select using (private.is_admin());

-- Devuelve el motivo si el texto insinúa arreglar por fuera / pasar el contacto
create or replace function private.offplatform_reason(p_text text)
returns text language plpgsql immutable set search_path = pg_catalog as $$
declare s text;
begin
  s := ' ' || regexp_replace(translate(lower(coalesce(p_text, '')), 'áéíóúü', 'aeiouu'), '\s+', ' ', 'g') || ' ';
  -- arreglar por fuera / hablar de la comisión (cualquier mención de "comisión" se bloquea)
  if s ~ '\mcomision'
     or s ~ '\m(lo que|cuanto|cuánto) (te |les |nos )?(cobra|se queda|se lleva|saca) (la app|la aplicacion|la plataforma|solucion ya)'
     or s ~ '\msin (la |pasar por la |usar la |la pagina de la )?(app|aplicacion|plataforma|pagina)\M'
     or s ~ '\m(por|de) ?a?fuera de (la )?(app|aplicacion|plataforma|pagina)\M'
     or s ~ '\m(arreglamos|arreglemos|coordinamos|coordinemos|tratamos|tratemos|pagame|pagas|me pagas|te cobro|cobrarte|lo vemos|lo hablamos|lo cerramos|cerramos) (todo |el trabajo |esto |lo demas |el resto )?por a?fuera\M'
     or s ~ '\m(ahorr\w*|evit\w*|sac\w*|salte\w*|esquiv\w*|no pag\w*|sin pagar) (la |las |esa |esta |de |ninguna )?comision'
     or s ~ '\mcomision(es)? (de la app )?(no|nos|te|me) (conviene|la ahorramos|ahorras|ahorramos|la pagues|la pagamos)'
     or s ~ '\m(la app|la aplicacion|la plataforma|ellos) (te |nos |se )?(cobra|queda|lleva|come)\w*( \w+){0,3} (comision|porcentaje|%|plata)'
     or s ~ '\mcancel\w*( \w+){0,3} (y|que) (te |lo |la )*(hago|arreglo|cobro|hacemos|arreglamos)\M'
     or s ~ '\marregl\w* (entre nosotros|directo|directamente|en privado|por privado|por otro lado)\M'
     or s ~ '\mno (hace falta|es necesario|necesitas|tenes que|hay que) (reservar|la reserva|pagar la reserva|usar la app|pasar por la app)\M'
     or s ~ '\mno (reserves|pagues la reserva|uses la app)\M'
     or s ~ '\mmas barato si (me pag|me transf|no (usamos|usas|pasamos|reserv)|lo arreglamos)'
     or s ~ '\m(te|le) (hago|dejo) (un )?(precio|descuento)( \w+){0,2} si (no|me pag|me transf|lo arreglamos|cancel)'
  then
    return 'fuera_de_la_app';
  end if;
  -- pasar el contacto o mudar la charla a otro lado
  -- cualquier @ (usuario de redes o mail)
  if position('@' in s) > 0 then return 'contacto'; end if;
  if s ~ '\m(te paso|paso|pasame|mandame|dame|me das|tenes|agendate|agendame|anota|anotate|guarda|guardate) (mi|tu|el mio|el tuyo) (numero|nro|num|cel|celu|celular|telefono|tel|mail|email|correo|contacto)\M'
     or s ~ '\m(whatsapp|wsp|wpp|whats|watsap|guasap|wasap|telegram|messenger)\M'
     or s ~ '\m(por|al|a mi|x) (ig|insta|instagram|face|facebook|mail|email|correo|signal)\M'
     or s ~ '\mmi (whatsapp|wsp|wpp|whats|watsap|guasap|wasap|ig|insta|instagram|face|facebook|telegram|mail|email|correo|numero|cel|celu|celular|telefono|contacto)\M'
     or s ~ '\m(escribime|hablame|mandame (un )?(mensaje|msj|audio|wsp|whatsapp)) (al|a mi|en|directo|por (?!aca|aqui|el chat|la app|este chat))'
     or s ~ '\m(llamame|agregame|seguime en|buscame en|contactame)\M'
  then
    return 'contacto';
  end if;
  return null;
end;
$$;

-- El filtro del chat: montos/fechas + bloqueo
create or replace function public.filter_message()
returns trigger language plpgsql security definer set search_path = public as $$
declare masked text; v_am numeric[]; v_dt date[]; v_reason text; v_count int; v_link text; v_orig text;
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

      v_reason := private.offplatform_reason(new.body);
      if v_reason is not null then
        v_orig := new.body;
        insert into public.chat_flags (message_id, application_id, sender_id, reason, original)
        values (new.id, new.application_id, new.sender_id, v_reason, v_orig);
        new.body := case v_reason
          when 'contacto' then 'Mensaje bloqueado: en Solución Ya los datos de contacto no se comparten. Todo se habla por este chat.'
          else 'Mensaje bloqueado: en Solución Ya no se puede arreglar por fuera de la app. Reservando por acá tenés garantía, devolución si no aparece y reseñas que suman.'
        end;
        new.flagged := true;
        new.meta := jsonb_build_object('blocked', v_reason);  -- lo que se dijo en un mensaje bloqueado no cuenta como acordado
        -- aviso al admin, como mucho uno cada 6 h por conversación
        v_link := 'chat.html?a=' || new.application_id;
        if not exists (select 1 from public.admin_events where kind = 'chat_flag' and link = v_link
                        and created_at > now() - interval '6 hours') then
          select count(*) into v_count from public.chat_flags
           where sender_id = new.sender_id and created_at > now() - interval '30 days';
          perform private.admin_event('chat_flag',
            case when v_count >= 3 then format('Reincidente: %s intentos de arreglar por fuera', v_count)
                 else 'Intento de arreglar por fuera de la app' end,
            format(E'%s escribió en el chat (bloqueado):\n"%s"\nMotivo: %s\nIntentos en 30 días: %s',
              private.person_line(new.sender_id, (select role::text = 'worker' from public.profiles where id = new.sender_id)),
              public.mask_contact_info(left(v_orig, 300)),
              case v_reason when 'contacto' then 'pasar el contacto' else 'arreglar por fuera / evitar la comisión' end, v_count),
            v_link, null,
            (select worker_id from public.applications where id = new.application_id));
        end if;
        return new;
      end if;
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

alter table public.admin_events drop constraint if exists admin_events_kind_check;
alter table public.admin_events add constraint admin_events_kind_check check (kind in
  ('booking_paid', 'job_done', 'problem', 'cancelled', 'overdue', 'new_worker', 'verification', 'withdrawal',
   'payment_reported', 'price_flag', 'chat_flag'));
