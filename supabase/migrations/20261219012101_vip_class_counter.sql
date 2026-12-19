-- ============================================================================
-- Contador de clases del Pase VIP
-- Fecha: 2026-12-19
-- ============================================================================
-- - fetch_my_vip_memberships devuelve clases totales, usadas y restantes
--   calculadas desde los tickets de las clases incluidas en el pase VIP.
-- - record_attendance (asistencia manual) marca el ticket de la sesión como
--   usado cuando el estudiante está presente o llega tarde, para que el
--   contador baje también por asistencia manual y no solo por escáner QR.
-- ============================================================================

create or replace function public.fetch_my_vip_memberships()
returns jsonb
language plpgsql
security definer
set search_path = public
as $fn$
declare
  v_result jsonb;
begin
  select coalesce(jsonb_agg(row_to_json(t)::jsonb), '[]'::jsonb)
    into v_result
    from (
      select vm.id,
             vm.organization_id,
             o.name as organization_name,
             vm.status,
             vm.price,
             vm.currency,
             vm.starts_at,
             vm.ends_at,
             p.name as plan_name,
             coalesce((
               select count(*)
                 from public.class_session_tickets cst
                 join public.class_passes cp on cp.id = cst.class_pass_id
                where cp.vip_membership_id = vm.id
                  and cst.status in ('issued', 'used')
             ), 0)::int as classes_total,
             coalesce((
               select count(*)
                 from public.class_session_tickets cst
                 join public.class_passes cp on cp.id = cst.class_pass_id
                where cp.vip_membership_id = vm.id
                  and cst.status = 'used'
             ), 0)::int as classes_used,
             coalesce((
               select count(*)
                 from public.class_session_tickets cst
                 join public.class_passes cp on cp.id = cst.class_pass_id
                where cp.vip_membership_id = vm.id
                  and cst.status = 'issued'
             ), 0)::int as classes_remaining
        from public.vip_memberships vm
        join public.organizations o on o.id = vm.organization_id
        left join public.organization_vip_plans p on p.id = vm.plan_id
       where vm.user_id = auth.uid()
       order by vm.created_at desc
    ) t;

  return v_result;
end;
$fn$;

grant execute on function public.fetch_my_vip_memberships() to authenticated;

create or replace function public.record_attendance(
  p_enrollment_id uuid,
  p_session_id uuid,
  p_status text default 'present',
  p_notes text default null
)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_org_id uuid;
begin
  if p_status not in ('present', 'absent', 'late') then
    raise exception 'Estado de asistencia inválido';
  end if;

  select dc.organization_id into v_org_id
    from public.class_enrollments ce
    join public.dance_classes dc on dc.id = ce.dance_class_id
   where ce.id = p_enrollment_id;

  if not found then
    raise exception 'La inscripción no existe';
  end if;

  if not exists (
    select 1 from public.organization_members om
     where om.organization_id = v_org_id
       and om.user_id = auth.uid()
       and om.is_active = true
       and om.role in ('owner', 'admin', 'instructor')
  ) then
    raise exception 'No tienes permiso para registrar asistencia';
  end if;

  if not exists (
    select 1
      from public.class_enrollments ce
      join public.dance_class_sessions s on s.dance_class_id = ce.dance_class_id
     where ce.id = p_enrollment_id
       and s.id = p_session_id
  ) then
    raise exception 'La sesión no corresponde a la clase de la inscripción';
  end if;

  if not exists (
    select 1 from public.class_enrollments
     where id = p_enrollment_id
       and status in ('active', 'approved')
  ) then
    raise exception 'El estudiante no tiene una inscripción activa';
  end if;

  insert into public.attendances (
    enrollment_id, session_id, status, notes, recorded_by
  )
  values (p_enrollment_id, p_session_id, p_status, p_notes, auth.uid())
  on conflict (enrollment_id, session_id)
  do update set
    status = excluded.status,
    notes = excluded.notes,
    recorded_by = excluded.recorded_by,
    updated_at = now();

  if p_status in ('present', 'late') then
    update public.class_session_tickets cst
       set status = 'used',
           used_at = coalesce(cst.used_at, now()),
           updated_at = now()
      from public.class_passes cp
     where cst.class_pass_id = cp.id
       and cp.enrollment_id = p_enrollment_id
       and cst.session_id = p_session_id
       and cst.status = 'issued';
  end if;
end;
$$;
