-- ============================================================================
-- Vencimiento de membresías: marcar expiradas, volver a permitir la compra y
-- avisar la renovación (1 día antes y todos los días mientras esté vencida).
-- Fecha: 2026-12-29
-- ============================================================================
-- Problema:
--   * Nada pasaba `subscriptions.status` de 'active' a 'expired' al llegar
--     `current_period_end`, así que la UI seguía mostrando "Activa" y
--     `request_organization_membership` rechazaba comprar un plan nuevo.
--   * `fn_notify_subscription_expirations` solo avisaba 5 y 3 días antes y la
--     limpieza diaria borraba esos avisos a la medianoche; no había aviso el
--     día del vencimiento ni después.
--
-- Solución:
--   1. `fn_expire_subscriptions()` + cron diario (00:15 Bolivia).
--   2. `request_organization_membership` ignora suscripciones `active` cuyo
--      período ya venció, para que se pueda comprar de nuevo.
--   3. `fn_notify_subscription_expirations` suma aviso 1 día antes y un aviso
--      diario mientras la organización siga sin membresía vigente ni pago
--      pendiente.

-- ─────────────────────────────────────────────────────────────────────────────
-- 1) Expirar suscripciones vencidas
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.fn_expire_subscriptions()
returns integer
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
declare
  v_count integer;
begin
  update public.subscriptions
     set status = 'expired',
         updated_at = now()
   where status = 'active'
     and current_period_end is not null
     and current_period_end <= now();

  get diagnostics v_count = row_count;
  return v_count;
end;
$fn$;

revoke all on function public.fn_expire_subscriptions()
  from public, anon, authenticated;
grant execute on function public.fn_expire_subscriptions()
  to service_role;

select cron.unschedule(jobid)
  from cron.job
 where jobname = 'expire-subscriptions';

-- 00:15 hora Bolivia (04:15 UTC).
select cron.schedule(
  'expire-subscriptions',
  '15 4 * * *',
  $job$select public.fn_expire_subscriptions();$job$
);

-- Aplica el vencimiento a las suscripciones que ya estaban vencidas.
select public.fn_expire_subscriptions();

-- ─────────────────────────────────────────────────────────────────────────────
-- 2) Poder comprar de nuevo cuando la suscripción activa ya venció
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.request_organization_membership(
  p_organization_id uuid,
  p_plan_id uuid,
  p_payment_note text default null
)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public, auth
as $fn$
declare
  v_subscription_id uuid;
  v_payment_id      uuid;
  v_amount          numeric;
  v_currency        char(3);
  v_interval        text;
  v_existing        record;
begin
  if auth.uid() is null or not exists (
    select 1 from public.organization_members om
    where om.organization_id = p_organization_id
      and om.user_id = auth.uid()
      and om.is_active
      and om.role::text in ('owner','admin','manager')
  ) then
    raise exception 'Solo un administrador de la organización puede solicitar membresía'
      using errcode = '42501';
  end if;

  select price, currency, interval::text
    into v_amount, v_currency, v_interval
  from public.subscription_plans
  where id = p_plan_id and is_active;

  if not found then
    raise exception 'El plan no existe o está inactivo';
  end if;

  select s.id, s.plan_id, s.status
    into v_existing
  from public.subscriptions s
  where s.organization_id = p_organization_id
    and (
      s.status in ('pending','past_due')
      or (
        s.status = 'active'
        and (s.current_period_end is null or s.current_period_end > now())
      )
    )
  order by s.created_at desc
  limit 1;

  if found then
    -- reintento de una solicitud pendiente: se reutiliza si aún no está pagada
    if v_existing.status = 'pending' and not exists (
      select 1 from public.payments p
      where p.subscription_id = v_existing.id
        and p.payment_type = 'subscription'
        and p.status = 'paid'
    ) then
      select id into v_payment_id
      from public.payments
      where subscription_id = v_existing.id and payment_type = 'subscription'
      order by created_at desc limit 1;

      return jsonb_build_object(
        'subscription_id', v_existing.id,
        'payment_id', v_payment_id,
        'amount', v_amount,
        'currency', v_currency,
        'payment_status', 'pending',
        'reused', true
      );
    end if;

    raise exception 'La organización ya tiene una membresía pendiente o vigente';
  end if;

  insert into public.subscriptions (organization_id, plan_id, status, requested_at, billing_interval)
  values (p_organization_id, p_plan_id, 'pending', now(),
          case when v_interval = 'yearly' then 'year' else 'month' end)
  returning id into v_subscription_id;

  insert into public.payments
    (payment_type, user_id, organization_id, subscription_id, amount, currency,
     status, provider, payment_method, metadata)
  values
    ('subscription', auth.uid(), p_organization_id, v_subscription_id, v_amount,
     v_currency, 'pending', 'manual_pending', 'manual',
     jsonb_build_object('payment_note', nullif(trim(p_payment_note), '')))
  returning id into v_payment_id;

  insert into public.audit_logs (user_id, action, entity_type, entity_id, new_values)
  values (auth.uid(), 'membership_requested', 'subscription', v_subscription_id,
          jsonb_build_object('payment_id', v_payment_id, 'plan_id', p_plan_id, 'amount', v_amount));

  return jsonb_build_object(
    'subscription_id', v_subscription_id,
    'payment_id', v_payment_id,
    'amount', v_amount,
    'currency', v_currency,
    'payment_status', 'pending'
  );
end;
$fn$;

revoke all on function public.request_organization_membership(uuid, uuid, text)
  from public, anon;
grant execute on function public.request_organization_membership(uuid, uuid, text)
  to authenticated, service_role;

-- ─────────────────────────────────────────────────────────────────────────────
-- 3) Avisos de vencimiento y renovación
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.fn_notify_subscription_expirations()
returns void
language plpgsql
security definer
set search_path = pg_catalog, public
as $fn$
begin
  -- Vencimiento en 5 días.
  insert into public.notifications (user_id, type, title, message, data, dedup_key)
  select
    om.user_id,
    'subscription_expiring_5d',
    'Tu suscripción vence en 5 días',
    'La suscripción de la academia "' || o.name || '" vencerá el '
      || to_char(s.current_period_end at time zone 'America/La_Paz', 'DD/MM/YYYY')
      || '. Renueva a tiempo para mantener tus servicios activos.',
    jsonb_build_object(
      'organization_id', o.id,
      'subscription_id', s.id,
      'screen', 'organization_membership'
    ),
    'sub_exp_5d_' || s.id || '_'
      || to_char(s.current_period_end at time zone 'America/La_Paz', 'YYYY-MM-DD')
  from public.subscriptions s
  join public.organizations o on o.id = s.organization_id
  join public.organization_members om on om.organization_id = o.id
  where s.status = 'active'
    and om.is_active = true
    and om.role in ('owner', 'admin')
    and (s.current_period_end at time zone 'America/La_Paz')::date
      = ((current_timestamp at time zone 'America/La_Paz')::date + 5)
  on conflict (dedup_key) do nothing;

  -- Vencimiento en 3 días.
  insert into public.notifications (user_id, type, title, message, data, dedup_key)
  select
    om.user_id,
    'subscription_expiring_3d',
    'Tu suscripción vence en 3 días',
    'Atención: quedan 3 días de suscripción para "' || o.name
      || '". Evita la suspensión de tus eventos y clases renovando hoy.',
    jsonb_build_object(
      'organization_id', o.id,
      'subscription_id', s.id,
      'screen', 'organization_membership'
    ),
    'sub_exp_3d_' || s.id || '_'
      || to_char(s.current_period_end at time zone 'America/La_Paz', 'YYYY-MM-DD')
  from public.subscriptions s
  join public.organizations o on o.id = s.organization_id
  join public.organization_members om on om.organization_id = o.id
  where s.status = 'active'
    and om.is_active = true
    and om.role in ('owner', 'admin')
    and (s.current_period_end at time zone 'America/La_Paz')::date
      = ((current_timestamp at time zone 'America/La_Paz')::date + 3)
  on conflict (dedup_key) do nothing;

  -- Vencimiento mañana.
  insert into public.notifications (user_id, type, title, message, data, dedup_key)
  select
    om.user_id,
    'subscription_expiring_1d',
    'Tu suscripción vence mañana',
    'La suscripción de la academia "' || o.name || '" vence el '
      || to_char(s.current_period_end at time zone 'America/La_Paz', 'DD/MM/YYYY')
      || '. Renovala hoy para no quedarte sin publicar.',
    jsonb_build_object(
      'organization_id', o.id,
      'subscription_id', s.id,
      'screen', 'organization_membership'
    ),
    'sub_exp_1d_' || s.id || '_'
      || to_char(s.current_period_end at time zone 'America/La_Paz', 'YYYY-MM-DD')
  from public.subscriptions s
  join public.organizations o on o.id = s.organization_id
  join public.organization_members om on om.organization_id = o.id
  where s.status = 'active'
    and om.is_active = true
    and om.role in ('owner', 'admin')
    and (s.current_period_end at time zone 'America/La_Paz')::date
      = ((current_timestamp at time zone 'America/La_Paz')::date + 1)
  on conflict (dedup_key) do nothing;

  -- Ya vencida: un aviso diario mientras la academia no tenga otra membresía
  -- vigente ni un pago pendiente (se limpia solo al día siguiente).
  insert into public.notifications (user_id, type, title, message, data, dedup_key)
  select
    om.user_id,
    'subscription_expired',
    'Tu membresía venció',
    'La membresía de la academia "' || o.name || '" venció el '
      || to_char(e.current_period_end at time zone 'America/La_Paz', 'DD/MM/YYYY')
      || '. Renovala para seguir creando clases y publicando eventos.',
    jsonb_build_object(
      'organization_id', o.id,
      'subscription_id', e.id,
      'screen', 'organization_membership'
    ),
    'sub_expired_' || e.id || '_'
      || to_char(current_timestamp at time zone 'America/La_Paz', 'YYYY-MM-DD')
  from (
    select distinct on (s.organization_id)
      s.id,
      s.organization_id,
      s.current_period_end
    from public.subscriptions s
    where s.status in ('active', 'expired')
      and s.current_period_end is not null
      and s.current_period_end <= now()
      and s.current_period_end > now() - interval '30 days'
      and not exists (
        select 1
          from public.subscriptions o
         where o.organization_id = s.organization_id
           and o.id <> s.id
           and (
             o.status in ('pending', 'past_due')
             or (
               o.status = 'active'
               and (o.current_period_end is null or o.current_period_end > now())
             )
           )
      )
    order by s.organization_id, s.current_period_end desc
  ) e
  join public.organizations o on o.id = e.organization_id
  join public.organization_members om on om.organization_id = o.id
  where o.is_active
    and om.is_active = true
    and om.role in ('owner', 'admin')
  on conflict (dedup_key) do nothing;
end;
$fn$;

revoke all on function public.fn_notify_subscription_expirations()
  from public, anon, authenticated;
grant execute on function public.fn_notify_subscription_expirations()
  to service_role;

notify pgrst, 'reload schema';
