-- Pruebas automáticas del circuito de la plata.
--
-- Cómo correrlas: pegar este archivo entero en el SQL Editor de Supabase (o pedírselo a Claude).
-- Crea usuarios y reservas de prueba, revisa cada número y al final DESHACE TODO
-- (termina siempre con un error a propósito que muestra el resultado, así no queda nada guardado).
--
-- El resultado aparece como:  RESULTADO: 22 OK, 0 FALLAS | ...detalle...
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
    foreach k in array array['w1','w2','w3','f1','w5','w6','w7','w8'] loop
      insert into public.jobs (client_id, trade_id, title, description, zone)
      values (case when k in ('w3', 'w6', 'w7') then c2 else c end, tr, 'Prueba ' || k, 'x', 'Palermo') returning id into jid;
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

  raise exception 'RESULTADO: % OK, % FALLAS | %', ok, bad, coalesce(nullif(log, ''), 'todo bien');
end $test$;
