-- ============================================================================
-- Aviso semanal de comisión: redacción según estado (pendiente / vencida)
-- Fecha: 2026-12-21
-- ============================================================================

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
  insert into public.notifications (user_id, type, title, message, data, dedup_key)
  select distinct
         om.user_id,
         'platform_commission_due',
         'Comisión de Beat Dance por pagar',
         format(
           'Semana %s–%s: %s %s en ventas confirmadas (pases/mensuales/VIP %s + entradas de eventos %s) × %s %% = %s %s de comisión. %s%s.',
           to_char(i.period_start, 'DD/MM'),
           to_char(i.period_end - 1, 'DD/MM'),
           to_char(i.base_amount, 'FM999999990.00'), i.currency,
           to_char(i.base_classes, 'FM999999990.00'),
           to_char(i.base_event_sales, 'FM999999990.00'),
           trim_scale(i.commission_percent),
           to_char(i.amount, 'FM999999990.00'), i.currency,
           case when i.status = 'overdue' then 'Venció el ' else 'Vence el ' end,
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

notify pgrst, 'reload schema';
