-- Asistencia manual: valida que la sesión pertenezca a la clase de la
-- inscripción y mantiene el permiso en owner/admin/instructor.
--
-- Sin esta validación, un RPC podía cruzar una inscripción de una clase con
-- una sesión de otra clase (incluso de otra organización).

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
end;
$$;
