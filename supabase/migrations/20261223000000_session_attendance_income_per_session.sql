-- ============================================================================
-- Ingreso por sesión en el informe de asistencia de una clase
-- Fecha: 2026-12-23
-- ============================================================================
-- El informe por sesión muestra el ingreso que genera cada estudiante en ESA
-- sesión (es la base para el pago a los maestros). Se calcula según el pase
-- que cubre la sesión (ticket en class_session_tickets):
--   * Pase por sesión/sesiones: precio por sesión (class_passes.price).
--   * Pase mensual: total del pase / sesiones de la clase en el mes del pase.
--   * Pase VIP: precio pagado / sesiones compradas del Pase VIP.
-- Cada registro de `attendance` devuelve `income` con ese monto. El `income`
-- total del estudiante (informe mensual) no cambia.
-- ============================================================================

create or replace function public.fetch_class_attendance(p_class_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public, pg_catalog
as $$
declare
  v_org_id   uuid;
  v_capacity integer;
  v_enrolled integer;
  v_title    text;
  v_price    numeric;
  v_currency text;
  v_sessions jsonb;
  v_students jsonb;
begin
  select organization_id, capacity, title, price, currency
    into v_org_id, v_capacity, v_title, v_price, v_currency
    from public.dance_classes
   where id = p_class_id;

  if not found then
    raise exception 'La clase no existe';
  end if;

  if not exists (
    select 1 from public.organization_members om
     where om.organization_id = v_org_id
       and om.user_id = auth.uid()
       and om.is_active = true
       and om.role::text in ('owner', 'admin', 'instructor', 'check_in_staff')
  ) then
    raise exception 'No tienes permiso para ver esta información';
  end if;

  select count(*)
    into v_enrolled
    from public.class_enrollments
   where dance_class_id = p_class_id
     and status::text in ('pending', 'approved', 'active');

  select coalesce(jsonb_agg(row_to_json(x)::jsonb order by x.session_date, x.start_at), '[]'::jsonb)
    into v_sessions
    from (
      select
        s.id as session_id,
        s.session_date,
        s.start_at,
        s.end_at,
        s.status,
        count(a.id) filter (where a.status = 'present') as present,
        count(a.id) filter (where a.status = 'late') as late,
        count(a.id) filter (where a.status = 'absent') as absent,
        greatest(
          v_enrolled
            - count(a.id) filter (where a.status in ('present', 'late', 'absent')),
          0
        ) as pending
        from public.dance_class_sessions s
        left join public.attendances a on a.session_id = s.id
       where s.dance_class_id = p_class_id
       group by s.id, s.session_date, s.start_at, s.end_at, s.status
    ) x;

  select coalesce(jsonb_agg(row_to_json(x)::jsonb order by x.last_name, x.first_name), '[]'::jsonb)
    into v_students
    from (
      select
        ce.id as enrollment_id,
        ce.user_id,
        p.first_name,
        p.last_name,
        ce.status as enrollment_status,
        count(a.id) as sessions_attended,
        (select count(*) from public.dance_class_sessions s2
          where s2.dance_class_id = p_class_id) as sessions_total,
        coalesce((
          select sum(
            case
              when cp.pass_type = 'vip' then coalesce(vm.price, 0)
              else cp.total_amount
            end
          )
            from public.class_passes cp
            left join public.vip_memberships vm on vm.id = cp.vip_membership_id
           where cp.enrollment_id = ce.id
             and cp.status <> 'cancelled'
        ), 0) as income,
        (select a2.status from public.attendances a2
          where a2.enrollment_id = ce.id
          order by a2.recorded_at desc limit 1) as last_attendance_status,
        (select a2.recorded_at from public.attendances a2
          where a2.enrollment_id = ce.id
          order by a2.recorded_at desc limit 1) as last_check_in_time,
        coalesce((
          select jsonb_agg(jsonb_build_object(
            'session_id', a3.session_id,
            'session_date', s3.session_date,
            'start_at', s3.start_at,
            'status', a3.status,
            'recorded_at', a3.recorded_at,
            'income', coalesce(inc.amount, 0)
          ) order by s3.session_date, s3.start_at)
          from public.attendances a3
          join public.dance_class_sessions s3 on s3.id = a3.session_id
          left join lateral (
            select round(
              case p_pass.pass_type
                when 'vip' then
                  case
                    when coalesce(vm.sessions_count, 0) > 0
                      then vm.price / vm.sessions_count
                    else 0
                  end
                when 'monthly' then
                  case
                    when p_pass.period_sessions > 0
                      then p_pass.total_amount / p_pass.period_sessions
                    else 0
                  end
                else
                  case
                    when p_pass.price > 0 then p_pass.price
                    when p_pass.session_count > 0
                      then p_pass.total_amount / p_pass.session_count
                    else 0
                  end
              end, 2) as amount
            from (
              select
                cp.pass_type,
                cp.price,
                cp.total_amount,
                cp.session_count,
                cp.vip_membership_id,
                (
                  select count(*)
                    from public.dance_class_sessions s4
                   where s4.dance_class_id = p_class_id
                     and s4.session_date between cp.starts_at and cp.ends_at
                     and s4.status <> 'cancelled'::public.class_session_status
                )::numeric as period_sessions
                from public.class_passes cp
               where cp.enrollment_id = ce.id
                 and cp.status <> 'cancelled'
                 and (
                   exists (
                     select 1
                       from public.class_session_tickets cst
                      where cst.class_pass_id = cp.id
                        and cst.session_id = s3.id
                        and cst.status <> 'cancelled'
                   )
                   or cp.pass_type in ('session', 'sessions')
                   or (
                     cp.pass_type in ('monthly', 'vip')
                     and s3.session_date between cp.starts_at and cp.ends_at
                   )
                 )
               order by
                 exists (
                   select 1
                     from public.class_session_tickets cst
                    where cst.class_pass_id = cp.id
                      and cst.session_id = s3.id
                      and cst.status <> 'cancelled'
                 ) desc,
                 case cp.pass_type
                   when 'vip' then 0
                   when 'monthly' then 1
                   else 2
                 end,
                 cp.created_at desc
               limit 1
            ) p_pass
            left join public.vip_memberships vm
              on vm.id = p_pass.vip_membership_id
          ) inc on true
          where a3.enrollment_id = ce.id
        ), '[]'::jsonb) as attendance
        from public.class_enrollments ce
        join public.profiles p on p.id = ce.user_id
        left join public.attendances a on a.enrollment_id = ce.id
       where ce.dance_class_id = p_class_id
         and ce.status::text in ('pending', 'approved', 'active')
       group by ce.id, ce.user_id, p.first_name, p.last_name, ce.status
    ) x;

  return jsonb_build_object(
    'capacity', v_capacity,
    'enrolled', v_enrolled,
    'class_title', v_title,
    'price', v_price,
    'currency', v_currency,
    'sessions', v_sessions,
    'students', v_students
  );
end;
$$;

grant execute on function public.fetch_class_attendance(uuid) to authenticated;
