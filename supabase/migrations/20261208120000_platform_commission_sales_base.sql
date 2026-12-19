-- ============================================================================
-- Corrección del modelo de comisiones
-- Fecha: 2026-12-08
-- ============================================================================
-- 1. La comisión de Beat Dance se calcula sobre las VENTAS CONFIRMADAS de la
--    academia (pases de clase, mensuales, VIP y entradas de eventos), no sobre
--    las membresías/publicaciones. Esa deuda la paga la academia a Beat Dance
--    con el QR generado sobre el comercio de la plataforma.
-- 2. La comisión de PagosYa por membresías y publicación de eventos es entre
--    Beat Dance y PagosYa: se consulta/paga desde la cuenta de la plataforma.
-- ============================================================================

-- Columnas: la base ya no es membresías/publicaciones sino clases/eventos.
do $do$
begin
  if exists (
    select 1 from information_schema.columns
     where table_schema = 'public'
       and table_name = 'platform_commission_invoices'
       and column_name = 'base_memberships'
  ) then
    alter table public.platform_commission_invoices
      rename column base_memberships to base_classes;
  end if;

  if exists (
    select 1 from information_schema.columns
     where table_schema = 'public'
       and table_name = 'platform_commission_invoices'
       and column_name = 'base_publications'
  ) then
    alter table public.platform_commission_invoices
      rename column base_publications to base_event_sales;
  end if;
end
$do$;

-- Generación: base = ventas confirmadas de la academia en el período.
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

-- El aviso al admin aclara que también debe revisar la comisión de PagosYa
-- de la plataforma (membresías + publicación de eventos).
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
  insert into public.notifications (user_id, type, title, message, data, dedup_key)
  select distinct
         om.user_id,
         'platform_commission_due',
         'Comisión de Beat Dance por pagar',
         format('Tenés %s %s de comisión sobre tus ventas. Vence el %s.',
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
         format('%s %s con comisión por cobrar (%s %s). Revisá también la '
                'comisión de PagosYa de membresías y publicaciones.',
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

notify pgrst, 'reload schema';
