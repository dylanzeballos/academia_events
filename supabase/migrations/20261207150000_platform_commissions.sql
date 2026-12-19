-- ============================================================================
-- Comisión de la plataforma (Beat Dance) y comisión de las academias (PagosYa)
-- Fecha: 2026-12-07
-- ============================================================================
-- Modelo:
--   1. Beat Dance cobra a cada academia un % (configurable) sobre lo que la
--      academia pagó por su membresía SaaS y por publicar eventos. El ciclo
--      cierra el domingo a las 00:00 (Bolivia); la factura vence el lunes 08:00.
--   2. Cada academia sigue pagando su comisión a PagosYa por sus ventas; el
--      panel admin solo la muestra (merchant_summary) y el contador suma las
--      dos cosas: facturas de Beat Dance pendientes + academias con deuda.
--   3. El pago de la factura de Beat Dance se hace con un checkout de PagosYa
--      sobre el comercio de la plataforma. Lo puede generar el admin o la
--      propia academia (misma factura). El webhook la marca pagada; el admin
--      también puede corregir el estado a mano.
--   4. Cada domingo a las 08:00 se avisa a las academias con deuda y al admin.
-- ============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- 1. Configuración de la comisión
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.payment_platform_config
  add column if not exists commission_percent numeric(6, 3) not null default 0,
  add column if not exists branding_mode text not null default 'powered_by_pagosya';

do $do$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'payment_platform_config_commission_percent_check'
  ) then
    alter table public.payment_platform_config
      add constraint payment_platform_config_commission_percent_check
      check (commission_percent >= 0 and commission_percent <= 100);
  end if;

  if not exists (
    select 1 from pg_constraint
    where conname = 'payment_platform_config_branding_mode_check'
  ) then
    alter table public.payment_platform_config
      add constraint payment_platform_config_branding_mode_check
      check (branding_mode in ('powered_by_pagosya', 'white_label'));
  end if;
end
$do$;

-- ─────────────────────────────────────────────────────────────────────────────
-- 2. Facturas de comisión por academia y período cerrado
-- ─────────────────────────────────────────────────────────────────────────────
create table if not exists public.platform_commission_invoices (
  id                   uuid primary key default gen_random_uuid(),
  organization_id      uuid not null references public.organizations (id) on delete cascade,
  period_start         date not null,
  period_end           date not null,
  currency             char(3) not null default 'BOB',
  base_memberships     numeric(12, 2) not null default 0,
  base_publications    numeric(12, 2) not null default 0,
  base_amount          numeric(12, 2) not null default 0,
  commission_percent   numeric(6, 3) not null,
  amount               numeric(12, 2) not null check (amount >= 0),
  status               text not null default 'pending'
                       check (status in ('pending', 'overdue', 'paid', 'void')),
  due_at               timestamptz not null,
  intent_id            uuid,
  payment_id           uuid references public.payments (id) on delete set null,
  paid_at              timestamptz,
  metadata             jsonb not null default '{}'::jsonb,
  created_at           timestamptz not null default now(),
  updated_at           timestamptz not null default now(),
  unique (organization_id, period_start, currency)
);

create index if not exists idx_platform_commission_invoices_org
  on public.platform_commission_invoices (organization_id, period_start desc);

create index if not exists idx_platform_commission_invoices_due
  on public.platform_commission_invoices (status, due_at);

alter table public.platform_commission_invoices enable row level security;

drop policy if exists platform_commission_invoices_admin_read
  on public.platform_commission_invoices;
create policy platform_commission_invoices_admin_read
  on public.platform_commission_invoices
  for select to authenticated
  using (private.is_platform_admin());

drop policy if exists platform_commission_invoices_org_read
  on public.platform_commission_invoices;
create policy platform_commission_invoices_org_read
  on public.platform_commission_invoices
  for select to authenticated
  using (private.has_org_role(organization_id, array['owner', 'admin']));

revoke all on public.platform_commission_invoices from anon, authenticated;
grant select on public.platform_commission_invoices to authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 3. Generación de facturas del período cerrado
--    Período: lunes 00:00 → domingo 00:00 (hora Bolivia), exclusivo al final.
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.fn_generate_platform_commission_invoices(
  p_period_start date default null
)
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
declare
  v_today       date := (now() at time zone 'America/La_Paz')::date;
  v_start       date;
  v_end         date;
  v_start_ts    timestamptz;
  v_end_ts      timestamptz;
  v_due         timestamptz;
  v_percent     numeric;
  v_org         record;
  v_memberships numeric;
  v_publications numeric;
  v_base        numeric;
  v_amount      numeric;
  v_count       integer := 0;
begin
  if p_period_start is not null then
    v_start := p_period_start;
  else
    -- Último lunes cuyo domingo ya cerró (00:00).
    v_start := date_trunc('week', (v_today - interval '1 day')::timestamp)::date;
    if v_start + 6 > v_today then
      v_start := v_start - 7;
    end if;
  end if;

  v_end := v_start + 6;            -- domingo 00:00 (exclusivo)
  if v_end > v_today then
    return 0;
  end if;

  v_start_ts := (v_start::timestamp) at time zone 'America/La_Paz';
  v_end_ts   := (v_end::timestamp) at time zone 'America/La_Paz';
  -- Vence el lunes 08:00 de Bolivia.
  v_due := ((v_end + 1)::timestamp + interval '8 hours') at time zone 'America/La_Paz';

  select commission_percent into v_percent
    from public.payment_platform_config
   where id = true;

  if coalesce(v_percent, 0) <= 0 then
    return 0;
  end if;

  for v_org in
    select id from public.organizations where is_active = true
  loop
    -- Membresías SaaS pagadas en el período.
    select coalesce(sum(p.amount), 0)
      into v_memberships
      from public.payments p
      left join public.subscriptions s on s.id = p.subscription_id
     where coalesce(p.organization_id, s.organization_id) = v_org.id
       and p.payment_type = 'subscription'
       and p.status = 'paid'
       and coalesce(p.paid_at, p.created_at) >= v_start_ts
       and coalesce(p.paid_at, p.created_at) < v_end_ts;

    -- Publicaciones de eventos pagadas en el período.
    select coalesce(sum(epp.amount), 0)
      into v_publications
      from public.event_publication_payments epp
      join public.events e on e.id = epp.event_id
     where e.organization_id = v_org.id
       and epp.paid_at is not null
       and epp.paid_at >= v_start_ts
       and epp.paid_at < v_end_ts;

    v_base := v_memberships + v_publications;
    if v_base <= 0 then
      continue;
    end if;

    v_amount := round(v_base * v_percent / 100.0, 2);
    if v_amount <= 0 then
      continue;
    end if;

    insert into public.platform_commission_invoices (
      organization_id, period_start, period_end, currency,
      base_memberships, base_publications, base_amount,
      commission_percent, amount, status, due_at
    )
    values (
      v_org.id, v_start, v_end, 'BOB',
      v_memberships, v_publications, v_base,
      v_percent, v_amount, 'pending', v_due
    )
    on conflict (organization_id, period_start, currency) do nothing;

    if found then
      v_count := v_count + 1;
    end if;
  end loop;

  return v_count;
end;
$fn$;

revoke all on function public.fn_generate_platform_commission_invoices(date)
  from public, anon, authenticated;

-- Marca vencidas las facturas que pasaron su fecha de pago.
create or replace function public.fn_mark_overdue_platform_commissions()
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
declare
  v_count integer;
begin
  update public.platform_commission_invoices
     set status = 'overdue',
         updated_at = now()
   where status = 'pending'
     and due_at < now();

  get diagnostics v_count = row_count;
  return v_count;
end;
$fn$;

revoke all on function public.fn_mark_overdue_platform_commissions()
  from public, anon, authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 4. Resumen para el panel admin
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.platform_commission_summary()
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
declare
  v_due_count     integer;
  v_overdue_count integer;
  v_total_due     numeric;
  v_percent       numeric;
  v_branding      text;
  v_invoices      jsonb;
begin
  if not private.is_platform_admin() then
    raise exception 'Acceso administrativo requerido' using errcode = '42501';
  end if;

  select count(*),
         count(*) filter (where status = 'overdue'),
         coalesce(sum(amount) filter (where status in ('pending', 'overdue')), 0)
    into v_due_count, v_overdue_count, v_total_due
    from public.platform_commission_invoices
   where status in ('pending', 'overdue');

  select commission_percent, branding_mode
    into v_percent, v_branding
    from public.payment_platform_config
   where id = true;

  select coalesce(jsonb_agg(to_jsonb(r) order by r.due_at), '[]'::jsonb)
    into v_invoices
    from (
      select i.id, i.organization_id, o.name as organization_name,
             i.period_start, i.period_end, i.currency,
             i.base_amount, i.commission_percent, i.amount,
             i.status, i.due_at, i.paid_at
        from public.platform_commission_invoices i
        join public.organizations o on o.id = i.organization_id
       where i.status in ('pending', 'overdue')
       order by (i.status = 'overdue') desc, i.due_at asc
       limit 100
    ) r;

  return jsonb_build_object(
    'due_count', v_due_count,
    'pending_count', v_due_count - v_overdue_count,
    'overdue_count', v_overdue_count,
    'total_due', v_total_due,
    'currency', 'BOB',
    'commission_percent', coalesce(v_percent, 0),
    'branding_mode', coalesce(v_branding, 'powered_by_pagosya'),
    'invoices', v_invoices
  );
end;
$fn$;

revoke all on function public.platform_commission_summary()
  from public, anon;
grant execute on function public.platform_commission_summary() to authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 5. Resumen para la academia (owner/admin)
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.my_platform_commissions(p_organization_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
declare
  v_due_count     integer;
  v_overdue_count integer;
  v_total_due     numeric;
  v_percent       numeric;
  v_invoices      jsonb;
begin
  if auth.uid() is null
     or not private.has_org_role(p_organization_id, array['owner', 'admin']) then
    raise exception 'Acceso requerido' using errcode = '42501';
  end if;

  select count(*),
         count(*) filter (where status = 'overdue'),
         coalesce(sum(amount) filter (where status in ('pending', 'overdue')), 0)
    into v_due_count, v_overdue_count, v_total_due
    from public.platform_commission_invoices
   where organization_id = p_organization_id
     and status in ('pending', 'overdue');

  select commission_percent into v_percent
    from public.payment_platform_config where id = true;

  select coalesce(jsonb_agg(to_jsonb(r) order by r.due_at), '[]'::jsonb)
    into v_invoices
    from (
      select i.id, i.organization_id, o.name as organization_name,
             i.period_start, i.period_end, i.currency,
             i.base_amount, i.commission_percent, i.amount,
             i.status, i.due_at, i.paid_at
        from public.platform_commission_invoices i
        join public.organizations o on o.id = i.organization_id
       where i.organization_id = p_organization_id
         and i.status in ('pending', 'overdue')
       order by (i.status = 'overdue') desc, i.due_at asc
       limit 50
    ) r;

  return jsonb_build_object(
    'due_count', v_due_count,
    'pending_count', v_due_count - v_overdue_count,
    'overdue_count', v_overdue_count,
    'total_due', v_total_due,
    'currency', 'BOB',
    'commission_percent', coalesce(v_percent, 0),
    'invoices', v_invoices
  );
end;
$fn$;

revoke all on function public.my_platform_commissions(uuid) from public, anon;
grant execute on function public.my_platform_commissions(uuid) to authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 6. Acciones del admin
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.admin_set_commission_percent(p_percent numeric)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
begin
  if not private.is_platform_admin() then
    raise exception 'Acceso administrativo requerido' using errcode = '42501';
  end if;
  if p_percent is null or p_percent < 0 or p_percent > 100 then
    raise exception 'El porcentaje debe estar entre 0 y 100';
  end if;

  update public.payment_platform_config
     set commission_percent = p_percent,
         updated_at = now()
   where id = true;

  insert into public.audit_logs (user_id, action, entity_type, entity_id, new_values)
  values (auth.uid(), 'platform_commission_percent_updated',
          'payment_platform_config', null,
          jsonb_build_object('commission_percent', p_percent));
end;
$fn$;

revoke all on function public.admin_set_commission_percent(numeric)
  from public, anon;
grant execute on function public.admin_set_commission_percent(numeric)
  to authenticated;

create or replace function public.admin_mark_platform_commission(
  p_invoice_id uuid,
  p_status text,
  p_reference text default null
)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
begin
  if not private.is_platform_admin() then
    raise exception 'Acceso administrativo requerido' using errcode = '42501';
  end if;
  if p_status not in ('pending', 'paid', 'void', 'overdue') then
    raise exception 'Estado de comisión inválido';
  end if;

  update public.platform_commission_invoices
     set status = p_status,
         paid_at = case when p_status = 'paid' then coalesce(paid_at, now())
                        else null end,
         metadata = case
                      when p_status = 'paid' then
                        metadata || jsonb_build_object(
                          'manual_reference', nullif(trim(p_reference), ''),
                          'reviewed_by', auth.uid(),
                          'reviewed_at', now()
                        )
                      else metadata
                    end,
         updated_at = now()
   where id = p_invoice_id;

  if not found then
    raise exception 'Comisión no encontrada';
  end if;

  insert into public.audit_logs (user_id, action, entity_type, entity_id, new_values)
  values (auth.uid(), 'platform_commission_' || p_status,
          'platform_commission_invoice', p_invoice_id,
          jsonb_build_object('status', p_status,
                             'reference', nullif(trim(p_reference), '')));
end;
$fn$;

revoke all on function public.admin_mark_platform_commission(uuid, text, text)
  from public, anon;
grant execute on function public.admin_mark_platform_commission(uuid, text, text)
  to authenticated;

-- Recalcular el período cerrado a pedido del admin (idempotente).
create or replace function public.admin_generate_platform_commissions()
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
begin
  if not private.is_platform_admin() then
    raise exception 'Acceso administrativo requerido' using errcode = '42501';
  end if;
  return public.fn_generate_platform_commission_invoices(null);
end;
$fn$;

revoke all on function public.admin_generate_platform_commissions()
  from public, anon;
grant execute on function public.admin_generate_platform_commissions()
  to authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 7. Confirmación del pago (webhook PagosYa)
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function private.fulfill_platform_commission(
  p_invoice_id uuid,
  p_organization_id uuid,
  p_user_id uuid,
  p_provider_payment_id text
)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
declare
  v_invoice    record;
  v_payment_id uuid;
begin
  select * into v_invoice
    from public.platform_commission_invoices
   where id = p_invoice_id
   for update;

  if not found then
    return jsonb_build_object('ok', false, 'reason', 'Comisión no encontrada');
  end if;
  if v_invoice.status = 'paid' then
    return jsonb_build_object('ok', true, 'already_paid', true);
  end if;
  if v_invoice.status not in ('pending', 'overdue') then
    return jsonb_build_object('ok', false, 'reason', 'Estado de comisión inválido');
  end if;
  if v_invoice.organization_id <> p_organization_id
     or p_organization_id is null then
    return jsonb_build_object('ok', false, 'reason', 'La organización no coincide');
  end if;

  insert into public.payments (
    payment_type, user_id, organization_id, amount, currency, status,
    provider, provider_payment_id, payment_method, paid_at, metadata
  )
  values (
    'other', p_user_id, v_invoice.organization_id, v_invoice.amount,
    v_invoice.currency, 'paid', 'pagosya', p_provider_payment_id, 'qr', now(),
    jsonb_build_object('kind', 'platform_commission', 'invoice_id', v_invoice.id)
  )
  returning id into v_payment_id;

  update public.platform_commission_invoices
     set status = 'paid',
         paid_at = now(),
         payment_id = v_payment_id,
         updated_at = now()
   where id = v_invoice.id;

  insert into public.notifications (user_id, type, title, message, data, dedup_key)
  select ur.user_id,
         'platform_commission_paid',
         'Comisión pagada',
         format('%s pagó su comisión de %s %s.',
                coalesce(o.name, 'Una academia'),
                to_char(v_invoice.amount, 'FM999999990.00'),
                v_invoice.currency),
         jsonb_build_object('invoice_id', v_invoice.id,
                            'organization_id', v_invoice.organization_id),
         'commission_paid:' || v_invoice.id::text || ':' || ur.user_id::text
    from public.user_roles ur
    left join public.organizations o on o.id = v_invoice.organization_id
   where ur.role = 'admin'
  on conflict (dedup_key) do nothing;

  return jsonb_build_object('ok', true, 'invoice_id', v_invoice.id,
                            'payment_id', v_payment_id);
end;
$fn$;

revoke all on function private.fulfill_platform_commission(uuid, uuid, uuid, text)
  from public, anon, authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 8. pagosya_apply_checkout_completed: agrega el tipo platform_commission
--    (se reemplaza la función completa vigente).
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.pagosya_apply_checkout_completed(p_event jsonb)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
declare
  v_data        jsonb := coalesce(p_event->'data', '{}'::jsonb);
  v_checkout_id text;
  v_order_ref   text;
  v_payment_id  text;
  v_amount      numeric;
  v_currency    text;
  v_affiliate   text := p_event->>'affiliate_id';
  v_order       record;
  v_intent      record;
  v_result      jsonb;
  v_session_ids uuid[];
begin
  v_checkout_id := nullif(coalesce(
    v_data->>'checkout_id', v_data->'checkout'->>'checkout_id', v_data->'checkout'->>'id'
  ), '');
  v_order_ref := nullif(coalesce(v_data->>'order_id', p_event->>'external_id'), '');
  v_payment_id := nullif(coalesce(
    v_data->>'payment_id', v_data->'payment'->>'id', v_data->>'id', p_event->>'id'
  ), '');
  v_amount := nullif(coalesce(v_data->>'amount', v_data->'checkout'->>'amount'), '')::numeric;
  v_currency := nullif(coalesce(v_data->>'currency', v_data->'checkout'->>'currency'), '');

  if v_checkout_id is null then
    raise exception 'checkout.completed sin checkout_id';
  end if;

  select * into v_intent
  from public.payment_intents
  where pagosya_checkout_id = v_checkout_id
  for update;

  if found then
    if v_affiliate is not null and v_affiliate <> v_intent.affiliate_id then
      raise exception 'affiliate_id % no corresponde al intent', v_affiliate;
    end if;
    if v_currency is not null and upper(trim(v_currency)) <> upper(trim(v_intent.currency)) then
      raise exception 'Moneda no coincide: % vs %', v_currency, v_intent.currency;
    end if;
    if v_amount is not null and v_amount <> v_intent.amount then
      raise exception 'Monto no coincide: % vs %', v_amount, v_intent.amount;
    end if;

    if v_intent.status = 'paid' then
      return jsonb_build_object('ok', true, 'already_paid', true, 'intent_id', v_intent.id);
    end if;
    if v_intent.status in ('cancelled','failed','refunded') then
      raise exception 'El intent % está en estado %', v_intent.id, v_intent.status;
    end if;

    if v_intent.kind = 'class_pass' then
      select array_agg(x::uuid)
        into v_session_ids
        from jsonb_array_elements_text(
          coalesce(v_intent.metadata->'session_ids', '[]'::jsonb)
        ) x;

      v_result := private.purchase_class_sessions_for_user(
        v_intent.reference_id, v_intent.user_id, coalesce(v_session_ids, '{}'::uuid[])
      );
      if coalesce((v_result->>'success')::boolean, false) is not true then
        raise exception '%', coalesce(v_result->>'reason', 'No se pudo crear el pase de clase');
      end if;

      insert into public.payments
        (payment_type, user_id, organization_id, amount, currency, status,
         provider, provider_payment_id, payment_method, paid_at, metadata)
      values
        ('other', v_intent.user_id, v_intent.organization_id,
         v_intent.amount, v_intent.currency, 'paid', 'pagosya', v_payment_id,
         'qr', now(),
         jsonb_build_object('kind', 'class_pass', 'enrollment_id', v_intent.reference_id,
                            'intent_id', v_intent.id, 'session_count', v_result->'session_count'));

    elsif v_intent.kind = 'class_monthly' then
      v_result := private.purchase_class_monthly_for_user(
        v_intent.reference_id, v_intent.user_id
      );
      if coalesce((v_result->>'success')::boolean, false) is not true then
        raise exception '%', coalesce(v_result->>'reason', 'No se pudo crear el pase mensual');
      end if;

      insert into public.payments
        (payment_type, user_id, organization_id, amount, currency, status,
         provider, provider_payment_id, payment_method, paid_at, metadata)
      values
        ('other', v_intent.user_id, v_intent.organization_id,
         v_intent.amount, v_intent.currency, 'paid', 'pagosya', v_payment_id,
         'qr', now(),
         jsonb_build_object('kind', 'class_monthly', 'enrollment_id', v_intent.reference_id,
                            'intent_id', v_intent.id));

    elsif v_intent.kind = 'vip_membership' then
      v_result := private.purchase_vip_for_user(
        v_intent.reference_id, v_intent.user_id
      );
      if coalesce((v_result->>'success')::boolean, false) is not true then
        raise exception '%', coalesce(v_result->>'reason', 'No se pudo activar el pase VIP');
      end if;

      insert into public.payments
        (payment_type, user_id, organization_id, amount, currency, status,
         provider, provider_payment_id, payment_method, paid_at, metadata)
      values
        ('other', v_intent.user_id, v_intent.organization_id,
         v_intent.amount, v_intent.currency, 'paid', 'pagosya', v_payment_id,
         'qr', now(),
         jsonb_build_object('kind', 'vip_membership', 'organization_id', v_intent.reference_id,
                            'vip_membership_id', v_result->'vip_membership_id',
                            'intent_id', v_intent.id));

    elsif v_intent.kind = 'membership' then
      v_result := private.fulfill_membership(v_intent.reference_id, v_intent.user_id, v_payment_id);
      if coalesce((v_result->>'ok')::boolean, false) is not true then
        raise exception 'No se pudo activar la membresía';
      end if;

    elsif v_intent.kind in ('event_publication','class_publication') then
      v_result := private.fulfill_publication(
        v_intent.id, v_intent.kind, v_intent.reference_id, v_intent.user_id,
        v_intent.organization_id, v_intent.amount, v_intent.currency, v_payment_id
      );

    elsif v_intent.kind = 'platform_commission' then
      v_result := private.fulfill_platform_commission(
        v_intent.reference_id, v_intent.organization_id, v_intent.user_id, v_payment_id
      );
      if coalesce((v_result->>'ok')::boolean, false) is not true then
        raise exception '%', coalesce(v_result->>'reason', 'No se pudo registrar la comisión');
      end if;

      update public.platform_commission_invoices
         set intent_id = v_intent.id,
             updated_at = now()
       where id = v_intent.reference_id;

    else
      raise exception 'Tipo de pago no soportado: %', v_intent.kind;
    end if;

    update public.payment_intents
       set status = 'paid',
           provider_payment_id = v_payment_id,
           paid_at = now(),
           updated_at = now()
     where id = v_intent.id;

    return jsonb_build_object('ok', true, 'kind', v_intent.kind,
                              'reference_id', v_intent.reference_id,
                              'intent_id', v_intent.id);
  end if;

  -- Órdenes de tickets
  select o.*, e.organization_id
    into v_order
  from public.orders o
  join public.events e on e.id = o.event_id
  where o.pagosya_checkout_id = v_checkout_id
     or (v_order_ref ~* '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'
         and o.id = v_order_ref::uuid)
  order by (o.pagosya_checkout_id = v_checkout_id) desc
  limit 1
  for update of o;

  if not found then
    raise exception 'Orden no encontrada para checkout %', v_checkout_id;
  end if;

  if v_affiliate is not null and not exists (
    select 1 from public.organization_payment_accounts a
    where a.organization_id = v_order.organization_id
      and a.affiliate_id = v_affiliate
  ) then
    raise exception 'affiliate_id % no corresponde a la organización', v_affiliate;
  end if;

  if v_currency is not null and upper(trim(v_currency)) <> upper(trim(v_order.currency)) then
    raise exception 'Moneda no coincide: % vs %', v_currency, v_order.currency;
  end if;
  if v_amount is not null and v_amount <> v_order.total_amount then
    raise exception 'Monto no coincide: % vs %', v_amount, v_order.total_amount;
  end if;

  if v_order.status in ('paid','completed') then
    return jsonb_build_object('ok', true, 'already_paid', true, 'order_id', v_order.id);
  end if;
  if v_order.status <> 'pending' then
    raise exception 'La orden % está en estado %', v_order.id, v_order.status;
  end if;

  perform public.confirm_event_order_payment_without_owner_check(v_order.id, 'pagosya', v_payment_id);

  update public.orders
     set paid_confirmed_at = now(), updated_at = now()
   where id = v_order.id;

  if v_order.pagosya_seat_ids is not null then
    perform public.pagosya_assign_seats(v_order.id, v_order.pagosya_seat_ids);
  end if;

  return jsonb_build_object('ok', true, 'kind', 'ticket', 'order_id', v_order.id);
end;
$fn$;

revoke all on function public.pagosya_apply_checkout_completed(jsonb)
  from public, anon, authenticated;
grant execute on function public.pagosya_apply_checkout_completed(jsonb)
  to service_role;

-- ─────────────────────────────────────────────────────────────────────────────
-- 9. Aviso semanal (domingo 08:00 Bolivia) a academias y admin
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.fn_notify_weekly_platform_commissions()
returns void
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
declare
  v_admin_count integer;
  v_admin_total numeric;
  v_week        text;
begin
  -- Academias con factura pendiente o vencida (owner/admin).
  insert into public.notifications (user_id, type, title, message, data, dedup_key)
  select distinct
         om.user_id,
         'platform_commission_due',
         'Comisión de Beat Dance por pagar',
         format('Tenés %s %s de comisión pendiente. Vence el %s.',
                to_char(i.amount, 'FM999999990.00'), i.currency,
                to_char(i.due_at at time zone 'America/La_Paz', 'DD/MM/YYYY HH24:MI')),
         jsonb_build_object('invoice_id', i.id,
                            'organization_id', i.organization_id,
                            'screen', 'organization_payments'),
         'commission_due:' || i.id::text || ':' || om.user_id::text
    from public.platform_commission_invoices i
    join public.organization_members om
      on om.organization_id = i.organization_id
   where i.status in ('pending', 'overdue')
     and om.is_active = true
     and om.role in ('owner', 'admin')
  on conflict (dedup_key) do nothing;

  -- Resumen semanal al admin de plataforma.
  select count(*), coalesce(sum(amount), 0)
    into v_admin_count, v_admin_total
    from public.platform_commission_invoices
   where status in ('pending', 'overdue');

  if v_admin_count = 0 then
    return;
  end if;

  v_week := to_char(now() at time zone 'America/La_Paz', 'IYYY-IW');

  insert into public.notifications (user_id, type, title, message, data, dedup_key)
  select ur.user_id,
         'platform_commission_summary',
         'Comisiones por cobrar',
         format('%s %s con comisión pendiente por %s %s.',
                v_admin_count,
                case when v_admin_count = 1 then 'academia' else 'academias' end,
                to_char(v_admin_total, 'FM999999990.00'), 'BOB'),
         jsonb_build_object('screen', 'pagosya',
                            'count', v_admin_count,
                            'total', v_admin_total),
         'commission_weekly:' || v_week || ':' || ur.user_id::text
    from public.user_roles ur
   where ur.role = 'admin'
  on conflict (dedup_key) do nothing;
end;
$fn$;

revoke all on function public.fn_notify_weekly_platform_commissions()
  from public, anon, authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 10. Jobs
--     Generar: domingo 04:05 UTC (00:05 Bolivia).
--     Vencidas: diario 04:10 UTC.
--     Aviso: domingo 12:00 UTC (08:00 Bolivia).
-- ─────────────────────────────────────────────────────────────────────────────
select cron.unschedule(jobid)
  from cron.job
 where jobname in (
   'platform-commissions-generate',
   'platform-commissions-overdue',
   'platform-commissions-reminder'
 );

select cron.schedule(
  'platform-commissions-generate',
  '5 4 * * 0',
  $job$select public.fn_generate_platform_commission_invoices(null);$job$
);

select cron.schedule(
  'platform-commissions-overdue',
  '10 4 * * *',
  $job$select public.fn_mark_overdue_platform_commissions();$job$
);

select cron.schedule(
  'platform-commissions-reminder',
  '0 12 * * 0',
  $job$
    select public.fn_mark_overdue_platform_commissions();
    select public.fn_notify_weekly_platform_commissions();
  $job$
);

notify pgrst, 'reload schema';
