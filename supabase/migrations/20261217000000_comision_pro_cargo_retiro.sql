-- Comisión con Pro (3,5 %), trabajos y meses sin comisión, cargo por retiro ($600)
-- y saldo "disponible" vs "pendiente" (para los premios que vienen).
-- Regla: todo se calcula acá y queda como movimientos de la billetera.

-- ---------- Configuración ----------
insert into public.settings (key, value) values
  ('pro_repeat_fee_rate', 0.035),
  ('withdrawal_fee', 600),
  ('pro_price', 9900),
  ('pro_launch_price', 4900),
  ('pro_launch_months', 3),
  ('pro_founder_free_months', 6),
  ('pro_min_rating', 4.3),
  ('free_monthly_applications', 10),
  ('reward_min_job_amount', 80000),
  ('reward_hold_days', 7),
  ('reward_new_clients_count', 5),
  ('reward_new_clients_amount', 10000),
  ('reward_rehire_count', 5),
  ('reward_rehire_days', 90),
  ('reward_rehire_amount', 10000),
  ('reward_summer_count', 20),
  ('reward_summer_amount', 25000),
  ('reward_budget_rate', 0.15)
on conflict (key) do nothing;

-- ---------- Perfil: Pro y beneficios sin comisión ----------
alter table public.profiles
  add column if not exists pro_until timestamptz,
  add column if not exists bonus_free_jobs int not null default 0 check (bonus_free_jobs >= 0),
  add column if not exists fee_free_until timestamptz;

create or replace function public.protect_profile_fields()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if not private.is_admin() and auth.uid() is not null
     and coalesce(current_setting('app.internal_profile_update', true), '') <> 'on' then
    new.role                := old.role;
    new.verification_status := old.verification_status;
    new.rating_avg          := old.rating_avg;
    new.rating_count        := old.rating_count;
    new.jobs_completed      := old.jobs_completed;
    new.is_pro              := old.is_pro;
    new.is_founder          := old.is_founder;
    new.free_jobs_left      := old.free_jobs_left;
    new.pro_until           := old.pro_until;
    new.bonus_free_jobs     := old.bonus_free_jobs;
    new.fee_free_until      := old.fee_free_until;
  end if;
  return new;
end;
$$;

create or replace function private.is_pro_active(p_worker uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select coalesce((select pro_until > now() from public.profiles where id = p_worker), false);
$$;

-- ---------- Reserva: tasa y motivo ----------
alter table public.bookings
  add column if not exists fee_reason text
    check (fee_reason in ('fundador', 'trabajo_gratis', 'mes_gratis', 'repite_pro', 'repite', 'nuevo')),
  add column if not exists fee_rate numeric(6,4);

update public.bookings set
  fee_reason = case when fee_waived then 'fundador' when is_repeat then 'repite' else 'nuevo' end,
  fee_rate = case when amount > 0 then round(worker_fee / amount, 4) else 0 end
where fee_reason is null;

create or replace function public.prepare_booking()
returns trigger language plpgsql security definer set search_path = public as $$
declare
  w public.profiles;
  v_in_use int;
begin
  if tg_op = 'INSERT' then
    new.status := 'pending_payment';
    select * into w from public.profiles where id = new.worker_id;
    new.is_repeat := exists (select 1 from public.bookings
      where worker_id = new.worker_id and client_id = new.client_id and status = 'released');

    -- 1) Fundador: primeros trabajos sin comisión
    select count(*) into v_in_use from public.bookings
      where worker_id = new.worker_id and fee_reason = 'fundador'
        and status not in ('released', 'cancelled', 'refunded');
    new.fee_waived := coalesce(w.free_jobs_left, 0) > v_in_use;

    if new.fee_waived then
      new.fee_reason := 'fundador';
    else
      -- 2) Trabajo sin comisión ganado (por ejemplo, por traer un cliente)
      select count(*) into v_in_use from public.bookings
        where worker_id = new.worker_id and fee_reason = 'trabajo_gratis'
          and status not in ('released', 'cancelled', 'refunded');
      if coalesce(w.bonus_free_jobs, 0) > v_in_use then
        new.fee_reason := 'trabajo_gratis';
      -- 3) Mes sin comisión (por invitar a un colega)
      elsif w.fee_free_until is not null and w.fee_free_until > now() then
        new.fee_reason := 'mes_gratis';
      elsif new.is_repeat and private.is_pro_active(new.worker_id) then
        new.fee_reason := 'repite_pro';
      elsif new.is_repeat then
        new.fee_reason := 'repite';
      else
        new.fee_reason := 'nuevo';
      end if;
    end if;

    new.fee_rate := case new.fee_reason
      when 'repite_pro' then private.setting('pro_repeat_fee_rate')
      when 'repite'     then private.setting('repeat_fee_rate')
      when 'nuevo'      then private.setting('worker_fee_rate')
      else 0 end;
    new.worker_notified_at := null;
    new.overdue_flagged_at := null;
  else
    new.fee_waived := old.fee_waived;
    new.is_repeat  := old.is_repeat;
    new.fee_reason := old.fee_reason;
    new.fee_rate   := old.fee_rate;
  end if;

  if new.materials_advance > new.amount * private.setting('max_materials_advance_rate') then
    raise exception 'El anticipo de materiales supera el máximo permitido';
  end if;
  if tg_op = 'INSERT' or new.amount <> old.amount then
    new.client_fee := round(new.amount * private.setting('client_fee_rate'), 2);
    new.worker_fee := round(new.amount * coalesce(new.fee_rate, private.setting('worker_fee_rate')), 2);
    new.deposit_amount := case when new.kind = 'diagnosis' then new.amount
                               else round(new.amount * private.setting('deposit_rate'), 2) end;
  else
    new.client_fee := old.client_fee;
    new.worker_fee := old.worker_fee;
    new.deposit_amount := old.deposit_amount;
  end if;
  if new.status = 'paid' and (tg_op = 'INSERT' or old.status <> 'paid') then
    new.paid_at := now();
  elsif tg_op = 'INSERT' then
    new.paid_at := null;
  else
    new.paid_at := old.paid_at;
  end if;
  if new.status = 'done_by_worker' and (tg_op = 'INSERT' or old.status <> 'done_by_worker') then
    new.done_at := now();
    new.auto_release_at := now() + make_interval(hours => private.setting('auto_release_hours')::int);
  end if;
  return new;
end;
$$;

-- Al liberar se descuenta el beneficio usado
create or replace function public.count_completed_job()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  if new.status = 'released' and old.status <> 'released' then
    new.released_at := now();
    perform set_config('app.internal_profile_update', 'on', true);
    update public.profiles
       set jobs_completed  = jobs_completed + 1,
           free_jobs_left  = case when new.fee_reason = 'fundador' then greatest(free_jobs_left - 1, 0) else free_jobs_left end,
           bonus_free_jobs = case when new.fee_reason = 'trabajo_gratis' then greatest(bonus_free_jobs - 1, 0) else bonus_free_jobs end
     where id = new.worker_id;
    perform set_config('app.internal_profile_update', 'off', true);
    update public.jobs set status = 'completed' where id = new.job_id;
  end if;
  return new;
end;
$$;

-- ---------- Billetera: disponible vs pendiente, nuevos tipos ----------
alter table public.wallet_entries
  add column if not exists available_at timestamptz not null default now();
alter table public.wallet_entries drop constraint if exists wallet_entries_kind_check;
alter table public.wallet_entries add constraint wallet_entries_kind_check check (kind in (
  'earning', 'compensation', 'withdrawal', 'withdrawal_reversal', 'adjustment',
  'withdrawal_fee', 'withdrawal_fee_reversal', 'premio'));

create or replace function public.wallet_balance(p_worker uuid default auth.uid())
returns numeric language sql stable security definer set search_path = public as $$
  select coalesce(sum(amount), 0) from public.wallet_entries
  where worker_id = p_worker and available_at <= now()
    and (p_worker = auth.uid() or private.is_admin());
$$;

create or replace function public.wallet_pending(p_worker uuid default auth.uid())
returns numeric language sql stable security definer set search_path = public as $$
  select coalesce(sum(amount), 0) from public.wallet_entries
  where worker_id = p_worker and available_at > now()
    and (p_worker = auth.uid() or private.is_admin());
$$;
revoke execute on function public.wallet_pending(uuid) from public, anon;
grant execute on function public.wallet_pending(uuid) to authenticated;

-- ---------- Retiros con cargo ----------
-- El profesional elige cuánto sacar del saldo (p_amount). Le transferimos p_amount - cargo.
alter table public.withdrawals add column if not exists fee numeric(12,2) not null default 0;

create or replace function public.request_withdrawal(p_amount numeric)
returns public.withdrawals language plpgsql security definer set search_path = public as $$
declare
  me public.profiles;
  acc public.payout_accounts;
  v_dni text;
  v_balance numeric;
  v_fee numeric := coalesce(private.setting('withdrawal_fee'), 0);
  w public.withdrawals;
begin
  select * into me from public.profiles where id = auth.uid();
  if me.id is null or me.role <> 'worker' then raise exception 'Solo los profesionales pueden retirar'; end if;
  if me.verification_status <> 'approved' then raise exception 'Necesitás tener la identidad verificada para retirar'; end if;
  select * into acc from public.payout_accounts where worker_id = me.id;
  if acc.worker_id is null then raise exception 'Cargá primero tu CBU o alias'; end if;
  if p_amount is null or p_amount < private.setting('min_withdrawal') then
    raise exception 'El retiro mínimo es de %', private.money(private.setting('min_withdrawal'));
  end if;
  if p_amount <= v_fee then raise exception 'El monto no cubre el cargo por retiro'; end if;
  if exists (select 1 from public.withdrawals where worker_id = me.id and status = 'requested') then
    raise exception 'Ya tenés un retiro en curso';
  end if;
  perform pg_advisory_xact_lock(hashtext(me.id::text));
  select coalesce(sum(amount), 0) into v_balance from public.wallet_entries
    where worker_id = me.id and available_at <= now();
  if p_amount > v_balance then raise exception 'No tenés saldo suficiente'; end if;
  select dni_full_name into v_dni from public.verifications
    where worker_id = me.id and status = 'approved' order by reviewed_at desc nulls last limit 1;
  insert into public.withdrawals (worker_id, amount, fee, cbu_alias, holder_name, dni_name, name_matches, due_at)
  values (me.id, round(p_amount - v_fee, 2), v_fee, acc.cbu_alias, acc.holder_name, v_dni,
          v_dni is not null and private.norm_name(v_dni) <@ private.norm_name(acc.holder_name),
          private.add_business_days(now(), private.setting('withdrawal_business_days')::int))
  returning * into w;
  insert into public.wallet_entries (worker_id, amount, kind, withdrawal_id, note)
  values (me.id, -w.amount, 'withdrawal', w.id, 'Retiro solicitado');
  if v_fee > 0 then
    insert into public.wallet_entries (worker_id, amount, kind, withdrawal_id, note)
    values (me.id, -v_fee, 'withdrawal_fee', w.id, 'Cargo por retiro');
  end if;
  return w;
end;
$$;

create or replace function public.admin_process_withdrawal(p_id uuid, p_action text, p_note text default null)
returns public.withdrawals language plpgsql security definer set search_path = public as $$
declare w public.withdrawals;
begin
  if not private.is_admin() then raise exception 'Solo administradores'; end if;
  select * into w from public.withdrawals where id = p_id for update;
  if w.id is null or w.status <> 'requested' then raise exception 'Ese retiro ya fue procesado'; end if;
  if p_action = 'paid' then
    update public.withdrawals set status = 'paid', processed_at = now(), processed_by = auth.uid(), transfer_ref = p_note
      where id = p_id returning * into w;
    perform private.notify(w.worker_id, 'withdrawal', 'Te transferimos tu retiro',
      format('Te enviamos %s a %s.', private.money(w.amount), w.cbu_alias), 'billetera.html', false);
  elsif p_action = 'rejected' then
    update public.withdrawals set status = 'rejected', processed_at = now(), processed_by = auth.uid(), reject_reason = p_note
      where id = p_id returning * into w;
    insert into public.wallet_entries (worker_id, amount, kind, withdrawal_id, note, created_by)
    values (w.worker_id, w.amount, 'withdrawal_reversal', w.id, 'Retiro rechazado: ' || coalesce(p_note, ''), auth.uid());
    if w.fee > 0 then
      insert into public.wallet_entries (worker_id, amount, kind, withdrawal_id, note, created_by)
      values (w.worker_id, w.fee, 'withdrawal_fee_reversal', w.id, 'Devolución del cargo por retiro', auth.uid());
    end if;
    perform private.notify(w.worker_id, 'withdrawal', 'No pudimos hacer tu retiro',
      coalesce(p_note, 'Revisá tus datos de cobro.') || ' La plata volvió a tu saldo.', 'billetera.html', false);
  else
    raise exception 'Acción inválida';
  end if;
  return w;
end;
$$;
