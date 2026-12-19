-- ============================================================================
-- Ingreso economico de los informes basado en compras, no en asistencia
-- Fecha: 2026-12-19
-- ============================================================================
-- - fetch_class_attendance: cada estudiante devuelve `income` = total pagado
--   por sus pases de la clase (sesiones compradas, pase mensual o precio del
--   Pase VIP vinculado). No depende de si asistio o no.
-- - fetch_org_vip_attendance: cada estudiante VIP devuelve `income` = precio
--   pagado por su Pase VIP vigente en el mes.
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
            'recorded_at', a3.recorded_at
          ) order by s3.session_date, s3.start_at)
          from public.attendances a3
          join public.dance_class_sessions s3 on s3.id = a3.session_id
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
  v_vip      uuid[];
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

  -- Alumnos VIP: con un pase de clase activo vigente en el mes.
  v_vip := array(
    select distinct ce.user_id
      from public.class_passes cp
      join public.class_enrollments ce on ce.id = cp.enrollment_id
      join public.dance_classes dc on dc.id = ce.dance_class_id
     where dc.organization_id = p_organization_id
       and cp.status = 'active'
       and cp.starts_at < v_end
       and cp.ends_at >= v_start
  );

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
        from public.dance_classes dc
        join public.dance_class_sessions s on s.dance_class_id = dc.id
        join public.attendances a on a.session_id = s.id
        join public.class_enrollments ce on ce.id = a.enrollment_id
       where dc.organization_id = p_organization_id
         and s.session_date >= v_start
         and s.session_date < v_end
         and ce.user_id = any(v_vip)
    ) c;

  select coalesce(jsonb_agg(
           jsonb_build_object(
             'user_id', u.user_id,
             'first_name', p.first_name,
             'last_name', p.last_name,
             'income', coalesce((
               select sum(vm.price)
                 from public.vip_memberships vm
                where vm.organization_id = p_organization_id
                  and vm.user_id = u.user_id
                  and vm.status <> 'cancelled'
                  and vm.starts_at < v_end
                  and vm.ends_at >= v_start
             ), 0)
           ) order by p.last_name, p.first_name), '[]'::jsonb)
    into v_students
    from (select distinct unnest(v_vip) as user_id) u
    join public.profiles p on p.id = u.user_id;

  select coalesce(jsonb_agg(row_to_json(m)), '[]'::jsonb)
    into v_marks
    from (
      select ce.user_id, dc.id as class_id, max(a.recorded_at) as recorded_at
        from public.attendances a
        join public.class_enrollments ce on ce.id = a.enrollment_id
        join public.dance_classes dc on dc.id = ce.dance_class_id
        join public.dance_class_sessions s on s.id = a.session_id
       where dc.organization_id = p_organization_id
         and s.session_date >= v_start
         and s.session_date < v_end
         and ce.user_id = any(v_vip)
       group by ce.user_id, dc.id
    ) m;

  return jsonb_build_object(
    'month_start', v_start,
    'classes', v_classes,
    'students', v_students,
    'marks', v_marks
  );
end;
$$;

grant execute on function public.fetch_class_attendance(uuid) to authenticated;
grant execute on function public.fetch_org_vip_attendance(uuid, date) to authenticated;
