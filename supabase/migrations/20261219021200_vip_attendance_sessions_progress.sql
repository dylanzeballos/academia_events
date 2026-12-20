-- ============================================================================
-- Informe VIP: progreso del Pase VIP por sesiones (sin fecha limite mensual)
-- Fecha: 2026-12-19
-- ============================================================================
-- Cada alumno VIP devuelve:
--   sessions_total     = sesiones compradas con su Pase VIP
--   sessions_attended  = sesiones asistidas (presente/tarde) en cualquier clase
--                        incluida en el pase, acumuladas hasta el mes consultado
--   sessions_remaining = sesiones que le quedan
-- Los marks son una entrada por sesion de clase asistida, para contar cuantas
-- sesiones asistio en cada clase.
-- ============================================================================

create or replace function public.fetch_org_vip_attendance(
  p_organization_id uuid,
  p_month date default current_date
)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_start    date := date_trunc('month', p_month)::date;
  v_end      date := (date_trunc('month', p_month) + interval '1 month')::date;
  v_classes  jsonb;
  v_students jsonb;
  v_marks    jsonb;
begin
  if not exists (
    select 1 from public.organization_members om
     where om.organization_id = p_organization_id
       and om.user_id = auth.uid()
       and om.is_active = true
       and om.role::text in ('owner', 'admin', 'instructor', 'check_in_staff')
  ) then
    raise exception 'No tienes permiso para ver esta información';
  end if;

  -- Clases incluidas en el pase donde algun alumno VIP tuvo asistencia
  -- hasta el mes consultado.
  select coalesce(jsonb_agg(
           jsonb_build_object(
             'id', c.id,
             'title', c.title,
             'price', c.price,
             'currency', c.currency,
             'sessions', c.sessions
           ) order by c.title), '[]'::jsonb)
    into v_classes
    from (
      select distinct dc.id, dc.title, dc.price, dc.currency,
        (select count(*) from public.dance_class_sessions s2
          where s2.dance_class_id = dc.id) as sessions
        from public.vip_memberships vm
        join public.dance_classes dc on dc.organization_id = vm.organization_id
        left join public.organization_vip_plans plan on plan.id = vm.plan_id
        join public.class_enrollments ce
          on ce.user_id = vm.user_id and ce.dance_class_id = dc.id
        join public.dance_class_sessions s on s.dance_class_id = dc.id
        join public.attendances a
          on a.session_id = s.id and a.enrollment_id = ce.id
       where vm.organization_id = p_organization_id
         and vm.status <> 'cancelled'
         and vm.starts_at < v_end
         and vm.ends_at >= v_start
         and a.status in ('present', 'late')
         and s.session_date >= vm.starts_at
         and s.session_date <= vm.ends_at
         and s.session_date < v_end
         and (
           vm.plan_id is null
           or plan.includes_all_classes
           or exists (
             select 1 from public.organization_vip_plan_classes vpc
              where vpc.plan_id = plan.id
                and vpc.dance_class_id = dc.id
           )
         )
    ) c;

  -- Progreso por alumno VIP: total comprado, asistidas y restantes.
  select coalesce(jsonb_agg(
           row_to_json(x)::jsonb order by x.last_name, x.first_name), '[]'::jsonb)
    into v_students
    from (
      select
        vm.user_id,
        p.first_name,
        p.last_name,
        vm.price as income,
        vm.sessions_count as sessions_total,
        a.attended as sessions_attended,
        greatest(vm.sessions_count - a.attended, 0) as sessions_remaining
        from public.vip_memberships vm
        join public.profiles p on p.id = vm.user_id
        left join public.organization_vip_plans plan on plan.id = vm.plan_id
        cross join lateral (
          select count(distinct s.id)::int as attended
            from public.class_enrollments ce
            join public.dance_classes dc on dc.id = ce.dance_class_id
            join public.dance_class_sessions s on s.dance_class_id = dc.id
            join public.attendances at
              on at.session_id = s.id and at.enrollment_id = ce.id
           where ce.user_id = vm.user_id
             and dc.organization_id = p_organization_id
             and at.status in ('present', 'late')
             and s.session_date >= vm.starts_at
             and s.session_date <= vm.ends_at
             and s.session_date < v_end
             and (
               vm.plan_id is null
               or plan.includes_all_classes
               or exists (
                 select 1 from public.organization_vip_plan_classes vpc
                  where vpc.plan_id = plan.id
                    and vpc.dance_class_id = dc.id
               )
             )
        ) a
       where vm.organization_id = p_organization_id
         and vm.status <> 'cancelled'
         and vm.starts_at < v_end
         and vm.ends_at >= v_start
    ) x;

  -- Un mark por sesion de clase asistida (presente/tarde) por alumno VIP.
  select coalesce(jsonb_agg(
           jsonb_build_object(
             'user_id', m.user_id,
             'class_id', m.class_id,
             'session_id', m.session_id,
             'session_date', m.session_date,
             'recorded_at', m.recorded_at
           ) order by m.session_date, m.recorded_at), '[]'::jsonb)
    into v_marks
    from (
      select distinct
        vm.user_id,
        dc.id as class_id,
        s.id as session_id,
        s.session_date,
        a.recorded_at
        from public.vip_memberships vm
        join public.class_enrollments ce on ce.user_id = vm.user_id
        join public.dance_classes dc
          on dc.id = ce.dance_class_id
         and dc.organization_id = p_organization_id
        join public.dance_class_sessions s on s.dance_class_id = dc.id
        join public.attendances a
          on a.session_id = s.id and a.enrollment_id = ce.id
        left join public.organization_vip_plans plan on plan.id = vm.plan_id
       where vm.organization_id = p_organization_id
         and vm.status <> 'cancelled'
         and vm.starts_at < v_end
         and vm.ends_at >= v_start
         and a.status in ('present', 'late')
         and s.session_date >= vm.starts_at
         and s.session_date <= vm.ends_at
         and s.session_date < v_end
         and (
           vm.plan_id is null
           or plan.includes_all_classes
           or exists (
             select 1 from public.organization_vip_plan_classes vpc
              where vpc.plan_id = plan.id
                and vpc.dance_class_id = dc.id
           )
         )
    ) m;

  return jsonb_build_object(
    'month_start', v_start,
    'classes', v_classes,
    'students', v_students,
    'marks', v_marks
  );
end;
$$;

grant execute on function public.fetch_org_vip_attendance(uuid, date) to authenticated;
