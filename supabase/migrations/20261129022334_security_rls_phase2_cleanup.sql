-- Limpieza posterior a la fase 2:
--   * elimina índices duplicados que ya existían con otro nombre;
--   * usa `(select auth.uid())` en las políticas nuevas para que Postgres lo
--     evalúe una sola vez por consulta;
--   * habilita RLS en `spatial_ref_sys` (catálogo PostGIS) con lectura pública,
--     que era el único ERROR de RLS restante.

drop index if exists public.idx_check_ins_event;
drop index if exists public.idx_class_enrollments_user;
drop index if exists public.idx_class_passes_enrollment;
drop index if exists public.idx_class_session_tickets_pass;
drop index if exists public.idx_dance_class_schedules_class;
drop index if exists public.idx_dance_class_sessions_class;
drop index if exists public.idx_dance_classes_organization;
drop index if exists public.idx_events_organization;
drop index if exists public.idx_ticket_types_event;
drop index if exists public.idx_tickets_user;

alter policy profiles_insert_own on public.profiles
  with check (id = (select auth.uid()));

alter policy profiles_update_own on public.profiles
  using (id = (select auth.uid()))
  with check (id = (select auth.uid()));

alter policy organization_members_read on public.organization_members
  using (
    user_id = (select auth.uid())
    or public.is_org_member(organization_id)
    or private.is_platform_admin()
  );

alter policy tickets_owner_read on public.tickets
  using (user_id = (select auth.uid()));

alter policy event_favorites_owner_read on public.event_favorites
  using (user_id = (select auth.uid()));
alter policy event_favorites_owner_insert on public.event_favorites
  with check (user_id = (select auth.uid()));
alter policy event_favorites_owner_delete on public.event_favorites
  using (user_id = (select auth.uid()));

-- Nota: `spatial_ref_sys` pertenece a PostGIS y no se puede alterar desde el
-- rol de migraciones (`must be owner of table spatial_ref_sys`). Se deja como
-- catálogo de solo lectura; el advisor lo marca, pero no es una tabla de la app.

notify pgrst, 'reload schema';
