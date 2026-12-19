-- ============================================================================
-- Contador de sesiones para todos los pases de clase
-- Fecha: 2026-12-19
-- ============================================================================
-- fetch_my_class_passes devuelve además sessions_total, sessions_used y
-- sessions_remaining para pases por sesiones, mensuales y VIP, calculados
-- desde class_session_tickets. Los tickets pasan a 'used' con el QR de
-- asistencia o con la asistencia manual (record_attendance).
-- ============================================================================

create or replace function public.fetch_my_class_passes()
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
      select cp.id,
             cp.starts_at,
             cp.ends_at,
             cp.status as pass_status,
             cp.pass_type,
             cp.session_count,
             cp.price,
             cp.currency,
             cp.total_amount,
             cp.vip_membership_id,
             ce.dance_class_id as class_id,
             ce.id as enrollment_id,
             dc.title as class_title,
             o.id as organization_id,
             o.name as organization_name,
             coalesce((
               select count(*)
                 from public.class_session_tickets cst
                where cst.class_pass_id = cp.id
                  and cst.status in ('issued', 'used')
             ), 0)::int as sessions_total,
             coalesce((
               select count(*)
                 from public.class_session_tickets cst
                where cst.class_pass_id = cp.id
                  and cst.status = 'used'
             ), 0)::int as sessions_used,
             coalesce((
               select count(*)
                 from public.class_session_tickets cst
                where cst.class_pass_id = cp.id
                  and cst.status = 'issued'
             ), 0)::int as sessions_remaining
        from public.class_passes cp
        join public.class_enrollments ce on ce.id = cp.enrollment_id
        join public.dance_classes dc on dc.id = ce.dance_class_id
        join public.organizations o on o.id = dc.organization_id
       where ce.user_id = auth.uid()
       order by cp.created_at desc
    ) t;

  return v_result;
end;
$fn$;

grant execute on function public.fetch_my_class_passes() to authenticated;
