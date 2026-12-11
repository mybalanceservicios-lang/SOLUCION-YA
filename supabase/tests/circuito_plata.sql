-- Pruebas automáticas del circuito de la plata.
--
-- Cómo correrlas: pegar este archivo entero en el SQL Editor de Supabase (o pedírselo a Claude).
-- Crea usuarios y reservas de prueba, revisa cada número y al final DESHACE TODO
-- (termina siempre con un error a propósito que muestra el resultado, así no queda nada guardado).
--
-- El resultado aparece como:  RESULTADO: 38 OK, 0 FALLAS | ...detalle...
-- Si alguna línea dice FALLA, algo que mueve plata se rompió: no publicar hasta arreglarlo.

do $test$
declare
  c   uuid := gen_random_uuid();   -- cliente
  c2  uuid := gen_random_uuid();   -- otro cliente
  w   uuid := gen_random_uuid();   -- profesional normal (sin beneficio de fundador)
  f   uuid := gen_random_uuid();   -- profesional fundador
  adm uuid := gen_random_uuid();   -- admin
  tr  text := (select id from public.trades order by sort_order limit 1);
  b   public.bookings;
  bid uuid;
  ok  int := 0; bad int := 0; log text := '';
  n   numeric;
begin
  -- ---------------------------------------------------------------- preparación
  insert into auth.users (id, email, raw_user_meta_data) values
    (c,   'test-c-'   || c   || '@prueba.test', '{"full_name":"Cliente Prueba","role":"client"}'),
    (c2,  'test-c2-'  || c2  || '@prueba.test', '{"full_name":"Cliente Dos","role":"client"}'),
    (w,   'test-w-'   || w   || '@prueba.test', '{"full_name":"Profesional Prueba","role":"worker"}'),
    (f,   'test-f-'   || f   || '@prueba.test', '{"full_name":"Fundador Prueba","role":"worker"}'),
    (adm, 'test-adm-' || adm || '@prueba.test', '{"full_name":"Admin Prueba"}');
  update public.profiles set role = 'worker', verification_status = 'approved', free_jobs_left = 0, is_founder = false where id = w;
  update public.profiles set role = 'worker', verification_status = 'approved', free_jobs_left = 3, is_founder = true  where id = f;
  update public.profiles set role = 'admin' where id = adm;
  update public.settings set value = 0 where key = 'same_day_grace_minutes';   -- para probar la cancelación tardía

  -- un pedido y una postulación por caso
  create temp table t_apps (who text primary key, app uuid) on commit drop;
  grant select on t_apps to authenticated;
  declare k text; jid uuid; aid uuid;
  begin
    foreach k in array array['w1','w2','w3','f1','w5','w6','w7','w8','w9','w10','w11','w12','w13','w14'] loop
      insert into public.jobs (client_id, trade_id, title, description, zone)
      values (case when k in ('w3', 'w6', 'w7', 'w11', 'w12', 'w13', 'w14') then c2 else c end, tr, 'Prueba ' || k, 'x', 'Palermo') returning id into jid;
      insert into public.applications (job_id, worker_id, initial_quote, quote_type, message)
      values (jid, case when k = 'f1' then f else w end, 100000, 'fixed', 'prueba') returning id into aid;
      insert into t_apps values (k, aid);
    end loop;
  end;

  -- ---------------------------------------------------------------- 1) Reserva normal: 7 % de comisión
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
  b := public.create_booking((select app from t_apps where who = 'w1'), 100000, now() + interval '5 days', 'job');
  bid := b.id;
  if b.deposit_amount = 15000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA reserva 15 % (' || b.deposit_amount || ') | '; end if;
  if b.worker_fee = 7000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA comisión 7 % (' || b.worker_fee || ') | '; end if;
  if b.worker_advance = 8000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA adelanto 8 % (' || b.worker_advance || ') | '; end if;
  if b.balance_in_person = 85000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA en mano 85 % (' || b.balance_in_person || ') | '; end if;
  if b.status = 'pending_payment' then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA estado inicial | '; end if;

  -- el cliente no puede bajar el monto ni marcarse pagado
  begin update public.bookings set amount = 50000 where id = bid; bad := bad + 1; log := log || 'FALLA cliente cambió el monto | ';
  exception when others then ok := ok + 1; end;
  begin update public.bookings set status = 'paid' where id = bid; bad := bad + 1; log := log || 'FALLA cliente se marcó pagado | ';
  exception when others then ok := ok + 1; end;

  -- ---------------------------------------------------------------- 2) Admin confirma el pago y se libera
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
  update public.bookings set status = 'paid' where id = bid returning * into b;
  if b.paid_at is not null then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA paid_at | '; end if;
  update public.bookings set status = 'released' where id = bid returning * into b;
  perform set_config('role', 'postgres', true);
  select coalesce(sum(amount), 0) into n from public.wallet_entries where worker_id = w;
  if n = 8000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA billetera tras liberar (' || n || ') | '; end if;
  if public.wallet_balance(w) = 8000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA wallet_balance | '; end if;
  perform set_config('role', 'authenticated', true);

  -- ---------------------------------------------------------------- 3) Cliente que repite: 5 %
  perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
  b := public.create_booking((select app from t_apps where who = 'w2'), 100000, now() + interval '5 days', 'job');
  if b.is_repeat and b.worker_fee = 5000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA cliente repite 5 % (' || b.worker_fee || ') | '; end if;
  -- otro cliente con el mismo profesional: 7 %
  perform set_config('request.jwt.claims', json_build_object('sub', c2, 'role', 'authenticated')::text, true);
  b := public.create_booking((select app from t_apps where who = 'w3'), 100000, now() + interval '5 days', 'job');
  if not b.is_repeat and b.worker_fee = 7000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA cliente nuevo 7 % | '; end if;

  -- ---------------------------------------------------------------- 4) Fundador: 0 % de comisión
  perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
  b := public.create_booking((select app from t_apps where who = 'f1'), 100000, now() + interval '5 days', 'job');
  if b.fee_waived and b.worker_fee = 0 and b.worker_advance = 15000 then ok := ok + 1;
  else bad := bad + 1; log := log || 'FALLA fundador 0 % (fee ' || b.worker_fee || ', adelanto ' || b.worker_advance || ') | '; end if;

  -- ---------------------------------------------------------------- 5) Cancelaciones
  -- 5a) sin pagar: se cancela sin plata de por medio
  b := public.create_booking((select app from t_apps where who = 'w5'), 100000, now() + interval '5 days', 'job');
  b := public.cancel_booking(b.id, 'prueba');
  if b.status = 'cancelled' and coalesce(b.refund_amount, 0) = 0 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA cancelar sin pagar | '; end if;

  -- 5b) cliente cancela con tiempo (> 24 h): se le devuelve la reserva menos la comisión
  perform set_config('request.jwt.claims', json_build_object('sub', c2, 'role', 'authenticated')::text, true);
  b := public.create_booking((select app from t_apps where who = 'w6'), 100000, now() + interval '5 days', 'job');
  bid := b.id;
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
  update public.bookings set status = 'paid' where id = bid;
  perform set_config('request.jwt.claims', json_build_object('sub', c2, 'role', 'authenticated')::text, true);
  b := public.cancel_booking(bid, 'prueba');
  if b.refund_amount = 8000 and b.worker_compensation = 0 and b.refund_status = 'pending' then ok := ok + 1;
  else bad := bad + 1; log := log || 'FALLA cliente cancela a tiempo (devuelve ' || b.refund_amount || ') | '; end if;

  -- 5c) cliente cancela tarde (< 24 h): no se devuelve, el profesional cobra la compensación
  perform set_config('request.jwt.claims', json_build_object('sub', c2, 'role', 'authenticated')::text, true);
  b := public.create_booking((select app from t_apps where who = 'w7'), 100000, now() + interval '5 hours', 'job');
  bid := b.id;
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
  update public.bookings set status = 'paid' where id = bid;
  perform set_config('request.jwt.claims', json_build_object('sub', c2, 'role', 'authenticated')::text, true);
  b := public.cancel_booking(bid, 'prueba');
  if b.refund_amount = 0 and b.worker_compensation = 8000 then ok := ok + 1;
  else bad := bad + 1; log := log || 'FALLA cliente cancela tarde (comp ' || b.worker_compensation || ') | '; end if;
  perform set_config('role', 'postgres', true);
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
  if public.wallet_balance(w) = 16000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA compensación en billetera (' || public.wallet_balance(w) || ') | '; end if;
  perform set_config('role', 'authenticated', true);

  -- 5d) el profesional cancela una reserva paga: se devuelve TODA la reserva
  perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
  b := public.create_booking((select app from t_apps where who = 'w8'), 100000, now() + interval '5 days', 'job');
  bid := b.id;
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
  update public.bookings set status = 'paid' where id = bid;
  perform set_config('request.jwt.claims', json_build_object('sub', w, 'role', 'authenticated')::text, true);
  b := public.cancel_booking(bid, 'prueba');
  if b.refund_amount = 15000 and b.cancelled_by = 'worker' then ok := ok + 1;
  else bad := bad + 1; log := log || 'FALLA profesional cancela (devuelve ' || b.refund_amount || ') | '; end if;

  -- ---------------------------------------------------------------- 6) Confirmación del precio por el profesional
  perform set_config('request.jwt.claims', json_build_object('sub', c2, 'role', 'authenticated')::text, true);
  select * into b from public.bookings where application_id = (select app from t_apps where who = 'w3');
  perform set_config('request.jwt.claims', json_build_object('sub', w, 'role', 'authenticated')::text, true);
  b := public.answer_booking_price(b.id, false, 120000);
  if b.status = 'cancelled' and b.worker_price_claim = 120000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA precio no confirmado | '; end if;
  begin perform public.answer_booking_price(b.id, true); bad := bad + 1; log := log || 'FALLA respondió dos veces | ';
  exception when others then ok := ok + 1; end;

  -- ---------------------------------------------------------------- 7) Retiros
  begin perform public.request_withdrawal(5000); bad := bad + 1; log := log || 'FALLA retiro menor al mínimo | ';
  exception when others then ok := ok + 1; end;
  perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
  begin perform public.admin_adjust_wallet(c, 99999, 'trampa'); bad := bad + 1; log := log || 'FALLA cliente ajustó billetera | ';
  exception when others then ok := ok + 1; end;


  -- ---------------------------------------------------------------- 8) Plan Pro: 3,5 % solo con clientes que repiten
  perform set_config('role', 'postgres', true);
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
  update public.profiles set pro_until = now() + interval '30 days' where id = w;
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
  b := public.create_booking((select app from t_apps where who = 'w9'), 100000, now() + interval '5 days', 'job');
  if b.fee_reason = 'repite_pro' and b.worker_fee = 3500 and b.worker_advance = 11500 then ok := ok + 1;
  else bad := bad + 1; log := log || 'FALLA Pro repite 3,5 % (' || b.fee_reason || ' ' || b.worker_fee || ') | '; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', c2, 'role', 'authenticated')::text, true);
  b := public.create_booking((select app from t_apps where who = 'w11'), 100000, now() + interval '5 days', 'job');
  if b.fee_reason = 'nuevo' and b.worker_fee = 7000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA Pro con cliente nuevo debe ser 7 % (' || b.worker_fee || ') | '; end if;
  -- Pro vencido: vuelve al 5 %
  perform set_config('role', 'postgres', true);
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
  update public.profiles set pro_until = now() - interval '1 day' where id = w;
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
  b := public.create_booking((select app from t_apps where who = 'w10'), 100000, now() + interval '5 days', 'job');
  if b.fee_reason = 'repite' and b.worker_fee = 5000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA Pro vencido debe ser 5 % (' || b.worker_fee || ') | '; end if;
  -- el profesional no puede darse Pro ni beneficios a sí mismo
  perform set_config('request.jwt.claims', json_build_object('sub', w, 'role', 'authenticated')::text, true);
  update public.profiles set pro_until = now() + interval '1 year', bonus_free_jobs = 50, fee_free_until = now() + interval '1 year' where id = w;
  perform set_config('role', 'postgres', true);
  if (select pro_until < now() and bonus_free_jobs = 0 and fee_free_until is null from public.profiles where id = w) then ok := ok + 1;
  else bad := bad + 1; log := log || 'FALLA el profesional se dio beneficios solo | '; end if;

  -- ---------------------------------------------------------------- 9) Trabajo sin comisión ganado y mes sin comisión
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
  update public.profiles set bonus_free_jobs = 1 where id = w;
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', c2, 'role', 'authenticated')::text, true);
  b := public.create_booking((select app from t_apps where who = 'w12'), 100000, now() + interval '5 days', 'job');
  bid := b.id;
  if b.fee_reason = 'trabajo_gratis' and b.worker_fee = 0 and b.worker_advance = 15000 then ok := ok + 1;
  else bad := bad + 1; log := log || 'FALLA trabajo gratis 0 % (' || b.fee_reason || ' ' || b.worker_fee || ') | '; end if;
  b := public.create_booking((select app from t_apps where who = 'w13'), 100000, now() + interval '5 days', 'job');
  if b.fee_reason = 'nuevo' and b.worker_fee = 7000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA el trabajo gratis se usó dos veces | '; end if;
  perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
  update public.bookings set status = 'paid' where id = bid;
  update public.bookings set status = 'released' where id = bid;
  perform set_config('role', 'postgres', true);
  if (select bonus_free_jobs from public.profiles where id = w) = 0 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA no se descontó el trabajo gratis | '; end if;
  update public.profiles set fee_free_until = now() + interval '30 days' where id = w;
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', c2, 'role', 'authenticated')::text, true);
  b := public.create_booking((select app from t_apps where who = 'w14'), 100000, now() + interval '5 days', 'job');
  if b.fee_reason = 'mes_gratis' and b.worker_fee = 0 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA mes sin comisión (' || b.fee_reason || ') | '; end if;

  -- ---------------------------------------------------------------- 10) Retiro con cargo de $600
  -- saldo: 8.000 (w1) + 8.000 (compensación w7) + 15.000 (trabajo gratis w12) = 31.000
  perform set_config('role', 'postgres', true);
  insert into public.payout_accounts (worker_id, cbu_alias, holder_name) values (w, 'prueba.alias', 'Profesional Prueba')
    on conflict (worker_id) do nothing;
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', w, 'role', 'authenticated')::text, true);
  if public.wallet_balance(w) = 31000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA saldo antes del retiro (' || public.wallet_balance(w) || ') | '; end if;
  declare wd public.withdrawals;
  begin
    wd := public.request_withdrawal(20000);
    if wd.amount = 19400 and wd.fee = 600 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA retiro: transferir 19.400 (' || wd.amount || ') | '; end if;
    if public.wallet_balance(w) = 11000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA saldo tras retiro (' || public.wallet_balance(w) || ') | '; end if;
    if (select count(*) from public.wallet_entries where withdrawal_id = wd.id and kind = 'withdrawal_fee' and amount = -600) = 1 then ok := ok + 1;
    else bad := bad + 1; log := log || 'FALLA el cargo no quedó como movimiento | '; end if;
    perform set_config('request.jwt.claims', json_build_object('sub', adm, 'role', 'authenticated')::text, true);
    perform public.admin_process_withdrawal(wd.id, 'rejected', 'prueba');
    if public.wallet_balance(w) = 31000 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA rechazo no devolvió retiro + cargo (' || public.wallet_balance(w) || ') | '; end if;
  end;

  -- ---------------------------------------------------------------- 11) Premio pendiente: no se puede retirar antes de tiempo
  perform set_config('role', 'postgres', true);
  insert into public.wallet_entries (worker_id, amount, kind, note, available_at)
  values (w, 10000, 'premio', 'Premio de prueba', now() + interval '7 days');
  perform set_config('role', 'authenticated', true);
  perform set_config('request.jwt.claims', json_build_object('sub', w, 'role', 'authenticated')::text, true);
  if public.wallet_balance(w) = 31000 and public.wallet_pending(w) = 10000 then ok := ok + 1;
  else bad := bad + 1; log := log || 'FALLA premio pendiente contado como disponible | '; end if;
  begin perform public.request_withdrawal(35000); bad := bad + 1; log := log || 'FALLA se retiró un premio pendiente | ';
  exception when others then ok := ok + 1; end;
  -- otro no ve la billetera ajena
  perform set_config('request.jwt.claims', json_build_object('sub', c, 'role', 'authenticated')::text, true);
  if public.wallet_balance(w) = 0 and public.wallet_pending(w) = 0 then ok := ok + 1; else bad := bad + 1; log := log || 'FALLA un cliente ve la billetera ajena | '; end if;

  raise exception 'RESULTADO: % OK, % FALLAS | %', ok, bad, coalesce(nullif(log, ''), 'todo bien');
end $test$;
