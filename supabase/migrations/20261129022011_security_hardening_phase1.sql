-- Fase 1 de seguridad: cierra escrituras anónimas y funciones peligrosas.
--
-- ✅ APLICADA en el proyecto (versión 20261129022011).
--
-- No activa RLS: la app escribe organigrama, clases y horarios con la sesión
-- del usuario (`authenticated`), así que las políticas viven en
-- 20261129022055_security_rls_phase2.sql (también aplicada).
--
-- Qué resuelve:
--   1. `anon` deja de poder escribir cualquier tabla pública (la anon key
--      viaja en el APK).
--   2. `authenticated` deja de poder escribir tablas que solo deben llenar
--      RPCs/Edge Functions (tickets, pases, check-ins, pagos, suscripciones).
--   3. `clone_venue_seats_to_event` valida que el usuario sea staff del
--      evento antes de tocar `events`/`event_seats`.
--   4. `preview_class_pass` solo devuelve cotizaciones de inscripciones
--      propias o de clases de una organización a la que pertenece el usuario.
--   5. Las funciones de recordatorios dejan de ser invocables por clientes.

-- ─────────────────────────────────────────────────────────────────────────────
-- 1) Sin escrituras anónimas en el esquema público
-- ─────────────────────────────────────────────────────────────────────────────
do $$
declare
  r record;
begin
  for r in
    select tablename
      from pg_tables
     where schemaname = 'public'
  loop
    execute format(
      'revoke insert, update, delete, truncate on public.%I from anon',
      r.tablename
    );
  end loop;
end $$;

-- ─────────────────────────────────────────────────────────────────────────────
-- 2) Tablas que solo deben escribir RPCs / Edge Functions con service role
-- ─────────────────────────────────────────────────────────────────────────────
revoke insert, update, delete, truncate on
  public.tickets,
  public.ticket_qr_codes,
  public.class_passes,
  public.class_session_tickets,
  public.class_ticket_qr_codes,
  public.check_ins,
  public.orders,
  public.payments,
  public.payment_intents,
  public.subscriptions,
  public.event_publication_payments,
  public.payouts,
  public.audit_logs,
  public.platform_fees,
  public.user_roles
from authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 3) Clonar butacas exige pertenecer a la organización del evento
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.clone_venue_seats_to_event(
  p_event_id uuid,
  p_venue_id uuid,
  p_default_price numeric default 50.0
)
returns void
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
begin
  if not (
    private.is_platform_admin()
    or exists (
      select 1
        from public.events e
        join public.organization_members m
          on m.organization_id = e.organization_id
       where e.id = p_event_id
         and m.user_id = auth.uid()
         and m.is_active = true
         and m.role in ('owner', 'admin', 'instructor')
    )
  ) then
    raise exception 'No autorizado para modificar las butacas de este evento'
      using errcode = '42501';
  end if;

  update public.events
     set venue_id = p_venue_id
   where id = p_event_id;

  delete from public.event_seats where event_id = p_event_id;

  insert into public.event_seats (
    event_id,
    seat_row,
    seat_number,
    section,
    grid_x,
    grid_y,
    x,
    y,
    rotation,
    seat_label,
    price,
    is_blocked
  )
  select
    p_event_id,
    seat_row,
    seat_number,
    section,
    grid_x,
    grid_y,
    x,
    y,
    rotation,
    seat_label,
    p_default_price,
    coalesce(is_blocked_by_default, false)
  from public.venue_template_seats
  where venue_id = p_venue_id;
end;
$$;

revoke all on function public.clone_venue_seats_to_event(uuid, uuid, numeric)
  from PUBLIC, anon;
grant execute on function public.clone_venue_seats_to_event(uuid, uuid, numeric)
  to authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 4) Cotización de pase: solo el alumno dueño o staff de la organización
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function public.preview_class_pass(p_enrollment_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_quote jsonb;
  v_ids   uuid[];
begin
  if not exists (
    select 1
      from public.class_enrollments ce
     where ce.id = p_enrollment_id
       and (
         ce.user_id = auth.uid()
         or exists (
           select 1
             from public.dance_classes dc
             join public.organization_members m
               on m.organization_id = dc.organization_id
            where dc.id = ce.dance_class_id
              and m.user_id = auth.uid()
              and m.is_active = true
         )
       )
  ) then
    raise exception 'No autorizado' using errcode = '42501';
  end if;

  select array_agg(s.id)
    into v_ids
    from public.dance_class_sessions s
    join public.class_enrollments ce on ce.dance_class_id = s.dance_class_id
   where ce.id = p_enrollment_id
     and s.status = 'scheduled'::public.class_session_status
     and s.session_date >= current_date;

  v_quote := public.quote_class_sessions(
    p_enrollment_id,
    coalesce(v_ids, '{}'::uuid[])
  );
  return v_quote;
end;
$$;

revoke all on function public.preview_class_pass(uuid) from PUBLIC, anon;
grant execute on function public.preview_class_pass(uuid) to authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- 5) Recordatorios: solo pg_cron / service role
-- ─────────────────────────────────────────────────────────────────────────────
revoke all on function public.fn_notify_subscription_expirations()
  from PUBLIC, anon, authenticated;
revoke all on function public.fn_notify_upcoming_class_sessions()
  from PUBLIC, anon, authenticated;
revoke all on function public.fn_notify_upcoming_events()
  from PUBLIC, anon, authenticated;

grant execute on function public.fn_notify_subscription_expirations()
  to service_role;
grant execute on function public.fn_notify_upcoming_class_sessions()
  to service_role;
grant execute on function public.fn_notify_upcoming_events()
  to service_role;

-- Las funciones de trigger no se invocan por RPC.
revoke all on function public.trg_clone_venue_seats()
  from PUBLIC, anon, authenticated;

notify pgrst, 'reload schema';
