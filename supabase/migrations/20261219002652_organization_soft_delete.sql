-- ============================================================================
-- Soft delete de academias (organizaciones)
-- Fecha: 2026-12-18
-- ============================================================================
-- - Solo puede ejecutarlo el propietario activo de la academia o un admin de
--   plataforma.
-- - Bloquea el borrado si existen compromisos vigentes: estudiantes inscritos
--   en clases/pases, entradas de eventos vigentes, pagos o intenciones
--   pendientes, comisiones pendientes, liquidaciones en proceso o suscripciones
--   pendientes/atrasadas.
-- - Marca deleted_at + is_active = false, desactiva miembros, oculta contenido
--   publicado y cancela la suscripción activa. Los datos históricos se conservan.
-- ============================================================================

create or replace function public.soft_delete_organization(p_organization_id uuid)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public, auth, private
as $$
declare
  v_uid uuid := auth.uid();
  v_now timestamptz := now();
  v_org public.organizations;
begin
  if v_uid is null then
    raise exception 'Tenés que iniciar sesión para eliminar una academia.'
      using errcode = '42501';
  end if;

  select * into v_org
  from public.organizations
  where id = p_organization_id
  for update;

  if not found or v_org.deleted_at is not null then
    raise exception 'La academia no existe o ya fue eliminada.'
      using errcode = 'P0002';
  end if;

  if not private.is_platform_admin() and not exists (
    select 1
    from public.organization_members om
    where om.organization_id = p_organization_id
      and om.user_id = v_uid
      and om.is_active
      and om.role::text = 'owner'
  ) then
    raise exception 'Solo el propietario de la academia o un administrador de plataforma puede eliminarla.'
      using errcode = '42501';
  end if;

  if exists (
    select 1
    from public.class_enrollments ce
    join public.dance_classes dc on dc.id = ce.dance_class_id
    where dc.organization_id = p_organization_id
      and ce.status::text in ('pending', 'approved', 'active')
  ) or exists (
    select 1
    from public.class_passes cp
    join public.class_enrollments ce on ce.id = cp.enrollment_id
    join public.dance_classes dc on dc.id = ce.dance_class_id
    where dc.organization_id = p_organization_id
      and cp.status = 'active'
      and (cp.ends_at is null or cp.ends_at >= current_date)
  ) then
    raise exception 'No se puede eliminar la academia porque tiene estudiantes inscritos en clases.'
      using errcode = 'P0001';
  end if;

  if exists (
    select 1
    from public.vip_memberships vm
    where vm.organization_id = p_organization_id
      and vm.status = 'active'
      and (vm.ends_at is null or vm.ends_at >= current_date)
  ) then
    raise exception 'No se puede eliminar la academia porque tiene estudiantes con Pase VIP activo.'
      using errcode = 'P0001';
  end if;

  if exists (
    select 1
    from public.orders o
    join public.events e on e.id = o.event_id
    where e.organization_id = p_organization_id
      and e.deleted_at is null
      and o.status::text in ('pending', 'paid')
      and coalesce(e.end_at, e.start_at, v_now) >= v_now
  ) then
    raise exception 'No se puede eliminar la academia porque tiene entradas vendidas o pagos pendientes de eventos vigentes.'
      using errcode = 'P0001';
  end if;

  if exists (
    select 1
    from public.payments p
    where p.organization_id = p_organization_id
      and p.status::text in ('pending', 'processing')
  ) then
    raise exception 'No se puede eliminar la academia porque tiene pagos pendientes o en proceso.'
      using errcode = 'P0001';
  end if;

  if exists (
    select 1
    from public.payment_intents pi
    where pi.organization_id = p_organization_id
      and pi.status::text in ('pending', 'processing')
      and (pi.expires_at is null or pi.expires_at > v_now)
  ) then
    raise exception 'No se puede eliminar la academia porque tiene cobros pendientes de confirmación.'
      using errcode = 'P0001';
  end if;

  if exists (
    select 1
    from public.platform_commission_invoices pci
    where pci.organization_id = p_organization_id
      and pci.status in ('pending', 'overdue')
  ) then
    raise exception 'No se puede eliminar la academia porque tiene comisiones pendientes de pago.'
      using errcode = 'P0001';
  end if;

  if exists (
    select 1
    from public.payouts po
    where po.organization_id = p_organization_id
      and po.status::text in ('pending', 'processing')
  ) then
    raise exception 'No se puede eliminar la academia porque tiene liquidaciones pendientes o en proceso.'
      using errcode = 'P0001';
  end if;

  if exists (
    select 1
    from public.subscriptions s
    where s.organization_id = p_organization_id
      and s.status::text in ('pending', 'past_due')
  ) then
    raise exception 'No se puede eliminar la academia porque tiene una membresía pendiente o con pago atrasado.'
      using errcode = 'P0001';
  end if;

  update public.organizations
     set deleted_at = v_now,
         is_active = false,
         updated_at = v_now
   where id = p_organization_id;

  update public.organization_members
     set is_active = false,
         updated_at = v_now
   where organization_id = p_organization_id
     and is_active;

  update public.events
     set status = 'draft',
         updated_at = v_now
   where organization_id = p_organization_id
     and status::text in ('published', 'pending');

  update public.dance_classes
     set status = 'draft',
         updated_at = v_now
   where organization_id = p_organization_id
     and status::text in ('published', 'pending');

  update public.organization_vip_plans
     set is_active = false,
         updated_at = v_now
   where organization_id = p_organization_id
     and is_active;

  update public.subscriptions
     set status = 'cancelled',
         cancelled_at = v_now,
         updated_at = v_now
   where organization_id = p_organization_id
     and status::text = 'active';

  insert into public.audit_logs(user_id, action, entity_type, entity_id, new_values)
  values (
    v_uid,
    'organization_soft_deleted',
    'organization',
    p_organization_id,
    jsonb_build_object('deleted_at', v_now, 'is_active', false)
  );
end;
$$;

revoke all on function public.soft_delete_organization(uuid) from public;
revoke all on function public.soft_delete_organization(uuid) from anon;
grant execute on function public.soft_delete_organization(uuid) to authenticated;
