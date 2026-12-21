-- ============================================================================
-- Comisión de Beat Dance: desglose del cálculo en notificación y panel
-- Fecha: 2026-12-21
-- ============================================================================
-- 1. Las facturas se pueden reemitir tras anularlas: el único por
--    (organization_id, period_start, currency) pasa a ser parcial y no aplica
--    a filas `void`.
-- 2. `platform_commission_summary` y `my_platform_commissions` devuelven
--    `base_classes` y `base_event_sales` para justificar la base.
-- 3. El aviso semanal explica el cálculo:
--    (pases/mensuales/VIP + entradas de eventos) × % = comisión.
-- 4. La limpieza diaria conserva los avisos de comisión mientras la factura
--    siga pendiente o vencida; al pagarse o anularse se eliminan.
-- ============================================================================

-- ─────────────────────────────────────────────────────────────────────────────
-- 1. Permitir reemitir una factura anulada en el mismo período
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.platform_commission_invoices
  drop constraint if exists platform_commission_invoices_organization_id_period_start_c_key;

create unique index if not exists platform_commission_invoices_active_period_uidx
  on public.platform_commission_invoices (organization_id, period_start, currency)
  where status <> 'void';

-- ─────────────────────────────────────────────────────────────────────────────
-- 2. Generación: la unicidad solo aplica a facturas no anuladas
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
  v_classes     numeric;
  v_event_sales numeric;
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
    -- Pases de clase (sesiones, mensual) y Pase VIP: los cobra la academia.
    select coalesce(sum(p.amount), 0)
      into v_classes
      from public.payments p
     where p.organization_id = v_org.id
       and p.status = 'paid'
       and p.payment_type = 'other'
       and p.metadata->>'kind' in ('class_pass', 'class_monthly', 'vip_membership')
       and coalesce(p.paid_at, p.created_at) >= v_start_ts
       and coalesce(p.paid_at, p.created_at) < v_end_ts;

    -- Entradas de eventos: ventas confirmadas en el período.
    select coalesce(sum(o.total_amount), 0)
      into v_event_sales
      from public.orders o
      join public.events e on e.id = o.event_id
     where e.organization_id = v_org.id
       and o.status in ('paid', 'completed')
       and coalesce(o.paid_confirmed_at, o.updated_at) >= v_start_ts
       and coalesce(o.paid_confirmed_at, o.updated_at) < v_end_ts;

    v_base := v_classes + v_event_sales;
    if v_base <= 0 then
      continue;
    end if;

    v_amount := round(v_base * v_percent / 100.0, 2);
    if v_amount <= 0 then
      continue;
    end if;

    insert into public.platform_commission_invoices (
      organization_id, period_start, period_end, currency,
      base_classes, base_event_sales, base_amount,
      commission_percent, amount, status, due_at
    )
    values (
      v_org.id, v_start, v_end, 'BOB',
      v_classes, v_event_sales, v_base,
      v_percent, v_amount, 'pending', v_due
    )
    on conflict (organization_id, period_start, currency)
      where status <> 'void'
      do nothing;

    if found then
      v_count := v_count + 1;
    end if;
  end loop;

  return v_count;
end;
$fn$;

revoke all on function public.fn_generate_platform_commission_invoices(date)
  from public, anon, authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 3. Resumen admin con desglose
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
             i.base_classes, i.base_event_sales, i.base_amount,
             i.commission_percent, i.amount,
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
-- 4. Resumen de la academia con desglose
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
             i.base_classes, i.base_event_sales, i.base_amount,
             i.commission_percent, i.amount,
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
-- 5. Aviso semanal con el cálculo justificado
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.fn_notify_weekly_platform_commissions()
returns void
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
declare
  v_admin_count  integer;
  v_admin_total  numeric;
  v_week         text;
  v_percent      numeric;
  v_branding     text;
  v_pagosya_rate integer;
begin
  -- Academias con factura pendiente o vencida (owner/admin).
  insert into public.notifications (user_id, type, title, message, data, dedup_key)
  select distinct
         om.user_id,
         'platform_commission_due',
         'Comisión de Beat Dance por pagar',
         format(
           'Semana %s–%s: %s %s en ventas confirmadas (pases/mensuales/VIP %s + entradas de eventos %s) × %s %% = %s %s de comisión. Vence el %s.',
           to_char(i.period_start, 'DD/MM'),
           to_char(i.period_end - 1, 'DD/MM'),
           to_char(i.base_amount, 'FM999999990.00'), i.currency,
           to_char(i.base_classes, 'FM999999990.00'),
           to_char(i.base_event_sales, 'FM999999990.00'),
           trim_scale(i.commission_percent),
           to_char(i.amount, 'FM999999990.00'), i.currency,
           to_char(i.due_at at time zone 'America/La_Paz', 'DD/MM/YYYY HH24:MI')
         ),
         jsonb_build_object(
           'invoice_id', i.id,
           'organization_id', i.organization_id,
           'screen', 'organization_payments',
           'period_start', i.period_start,
           'period_end', i.period_end,
           'base_classes', i.base_classes,
           'base_event_sales', i.base_event_sales,
           'base_amount', i.base_amount,
           'commission_percent', i.commission_percent,
           'amount', i.amount,
           'currency', i.currency,
           'due_at', i.due_at
         ),
         'commission_due:' || i.id::text || ':' || om.user_id::text
    from public.platform_commission_invoices i
    join public.organization_members om
      on om.organization_id = i.organization_id
   where i.status in ('pending', 'overdue')
     and om.is_active = true
     and om.role in ('owner', 'admin')
  on conflict (dedup_key) do update
     set title = excluded.title,
         message = excluded.message,
         data = excluded.data;

  select count(*), coalesce(sum(amount), 0)
    into v_admin_count, v_admin_total
    from public.platform_commission_invoices
   where status in ('pending', 'overdue');

  if v_admin_count = 0 then
    return;
  end if;

  select commission_percent, branding_mode
    into v_percent, v_branding
    from public.payment_platform_config
   where id = true;

  v_pagosya_rate := case when v_branding = 'white_label' then 2 else 1 end;
  v_week := to_char(now() at time zone 'America/La_Paz', 'IYYY-IW');

  insert into public.notifications (user_id, type, title, message, data, dedup_key)
  select ur.user_id,
         'platform_commission_summary',
         'Comisiones por cobrar',
         format(
           '%s %s con comisión de Beat Dance por cobrar (%s %s, %s %% sobre ventas confirmadas). La comisión de PagosYa de la plataforma (%s %%) se paga aparte desde el panel.',
           v_admin_count,
           case when v_admin_count = 1 then 'academia' else 'academias' end,
           to_char(v_admin_total, 'FM999999990.00'), 'BOB',
           trim_scale(coalesce(v_percent, 0)),
           v_pagosya_rate
         ),
         jsonb_build_object(
           'screen', 'pagosya',
           'count', v_admin_count,
           'total', v_admin_total,
           'commission_percent', coalesce(v_percent, 0),
           'pagosya_rate_percent', v_pagosya_rate,
           'branding_mode', coalesce(v_branding, 'powered_by_pagosya')
         ),
         'commission_weekly:' || v_week || ':' || ur.user_id::text
    from public.user_roles ur
   where ur.role = 'admin'
  on conflict (dedup_key) do update
     set title = excluded.title,
         message = excluded.message,
         data = excluded.data;
end;
$fn$;

revoke all on function public.fn_notify_weekly_platform_commissions()
  from public, anon, authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 6. Limpieza diaria: conservar avisos de comisión con factura activa
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.fn_cleanup_daily_notifications()
returns void
language sql
security definer
set search_path = pg_catalog, public
as $fn$
  delete from public.notifications n
   where n.created_at < (
     ((now() at time zone 'America/La_Paz')::date)
       at time zone 'America/La_Paz'
   )
     and not (
       n.type = 'platform_commission_due'
       and exists (
         select 1
           from public.platform_commission_invoices i
          where i.id::text = n.data->>'invoice_id'
            and i.status in ('pending', 'overdue')
       )
     )
     and not (
       n.type = 'platform_commission_summary'
       and exists (
         select 1
           from public.platform_commission_invoices i
          where i.status in ('pending', 'overdue')
       )
     );
$fn$;

revoke all on function public.fn_cleanup_daily_notifications()
  from public, anon, authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 7. Al pagar o anular una factura, retirar sus avisos pendientes
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function private.fn_platform_commission_notifications_cleanup()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
begin
  if new.status in ('paid', 'void') and old.status is distinct from new.status then
    delete from public.notifications
     where type = 'platform_commission_due'
       and data->>'invoice_id' = new.id::text;

    if not exists (
      select 1 from public.platform_commission_invoices
       where status in ('pending', 'overdue')
    ) then
      delete from public.notifications
       where type = 'platform_commission_summary';
    end if;
  end if;

  return new;
end;
$fn$;

revoke all on function private.fn_platform_commission_notifications_cleanup()
  from public, anon, authenticated;

drop trigger if exists trg_platform_commission_notifications_cleanup
  on public.platform_commission_invoices;

create trigger trg_platform_commission_notifications_cleanup
  after update of status on public.platform_commission_invoices
  for each row
  execute function private.fn_platform_commission_notifications_cleanup();

notify pgrst, 'reload schema';
