-- Las funciones de plata y admin solo para usuarios con sesión (igual controlan adentro quién llama)
revoke execute on function public.admin_adjust_wallet(uuid, numeric, text) from public, anon;
revoke execute on function public.admin_process_withdrawal(uuid, text, text) from public, anon;
revoke execute on function public.request_withdrawal(numeric) from public, anon;
revoke execute on function public.wallet_balance(uuid) from public, anon;

alter function private.norm_name(text) set search_path = pg_catalog;
alter function private.add_business_days(timestamptz, int) set search_path = pg_catalog;
alter function private.worker_level(int, numeric, int) set search_path = pg_catalog;
alter function private.money(numeric) set search_path = pg_catalog;
alter function private.when_text(timestamptz) set search_path = pg_catalog;
