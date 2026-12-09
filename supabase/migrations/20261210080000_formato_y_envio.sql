-- Montos con punto de miles en los mensajes de retiro, y estado "sending" para que un mail no salga dos veces
do $$
declare f text;
begin
  foreach f in array array['public.request_withdrawal(numeric)', 'public.admin_process_withdrawal(uuid,text,text)'] loop
    execute replace(replace(replace(pg_get_functiondef(f::regprocedure),
      $a$'El retiro mínimo es de $%', to_char(private.setting('min_withdrawal'), 'FM999G999G999')$a$,
      $a$'El retiro mínimo es de %', private.money(private.setting('min_withdrawal'))$a$),
      $a$'Te enviamos $%s a %s.', to_char(w.amount, 'FM999G999G999')$a$,
      $a$'Te enviamos %s a %s.', private.money(w.amount)$a$),
      'CREATE OR REPLACE FUNCTION', 'CREATE OR REPLACE FUNCTION');
  end loop;
end $$;

alter table public.admin_events drop constraint if exists admin_events_email_status_check;
alter table public.admin_events add constraint admin_events_email_status_check
  check (email_status in ('pending', 'sending', 'sent', 'failed', 'skipped'));

-- La función de mails toma un lote de forma atómica (sin duplicados si corre dos veces a la vez)
create or replace function public.claim_admin_emails(p_limit int default 20)
returns setof public.admin_events language sql security definer set search_path = public as $$
  update public.admin_events set email_status = 'sending'
   where id in (select id from public.admin_events
                 where email_status = 'pending'
                    or (email_status = 'sending' and created_at < now() - interval '15 minutes')
                 order by created_at limit p_limit for update skip locked)
  returning *;
$$;
revoke execute on function public.claim_admin_emails(int) from public, anon, authenticated;
grant execute on function public.claim_admin_emails(int) to service_role;
