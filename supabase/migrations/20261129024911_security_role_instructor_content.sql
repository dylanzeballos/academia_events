-- Permisos de contenido para instructor:
--   * puede crear/editar/eliminar clases, horarios, sesiones y eventos;
--   * sigue sin poder gestionar miembros, pagos, logos, datos de la
--     organización, accesos ni publicar/suspender eventos.
--
-- Ajusta RLS, el RPC de butacas y Storage de archivos de eventos.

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

  update public.events set venue_id = p_venue_id where id = p_event_id;
  delete from public.event_seats where event_id = p_event_id;

  insert into public.event_seats (
    event_id, seat_row, seat_number, section, grid_x, grid_y,
    x, y, rotation, seat_label, price, is_blocked
  )
  select
    p_event_id, seat_row, seat_number, section, grid_x, grid_y,
    x, y, rotation, seat_label, p_default_price,
    coalesce(is_blocked_by_default, false)
  from public.venue_template_seats
  where venue_id = p_venue_id;
end;
$$;

-- ─────────────────────────────────────────────────────────────────────────────
-- Clases
-- ─────────────────────────────────────────────────────────────────────────────
alter policy dance_classes_staff_write on public.dance_classes
  using (
    private.has_org_role(
      organization_id,
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      organization_id,
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  );

alter policy dance_class_schedules_staff_write on public.dance_class_schedules
  using (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  );

alter policy dance_class_sessions_staff_write on public.dance_class_sessions
  using (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  );

alter policy dance_class_categories_write on public.dance_class_categories
  using (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  );

alter policy dance_class_locations_write on public.dance_class_locations
  using (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  );

-- ─────────────────────────────────────────────────────────────────────────────
-- Eventos
-- ─────────────────────────────────────────────────────────────────────────────
drop policy if exists events_insert on public.events;
create policy events_insert on public.events
  for insert to authenticated
  with check (
    private.has_org_role(
      organization_id,
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  );

alter policy events_update on public.events
  using (
    private.has_org_role(
      organization_id,
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      organization_id,
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  );

alter policy "Permitir eliminar eventos a organizadores" on public.events
  using (
    private.has_org_role(
      organization_id,
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  );

alter policy event_dance_categories_write on public.event_dance_categories
  using (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  );

-- ─────────────────────────────────────────────────────────────────────────────
-- Tickets, ubicaciones e imágenes de eventos
-- ─────────────────────────────────────────────────────────────────────────────
alter policy ticket_types_manage on public.ticket_types
  using (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  );

alter policy event_locations_manage on public.event_locations
  using (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  );

alter policy event_images_manage on public.event_images
  using (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin', 'instructor']
    )
    or private.is_platform_admin()
  );

-- ─────────────────────────────────────────────────────────────────────────────
-- Storage de eventos (banners, QRs y documentos)
-- ─────────────────────────────────────────────────────────────────────────────
drop policy if exists event_files_insert on storage.objects;
create policy event_files_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = any (array['event-banners', 'event-qrs'])
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin', 'instructor']
    )
  );

drop policy if exists event_files_update on storage.objects;
create policy event_files_update on storage.objects
  for update to authenticated
  using (
    bucket_id = any (array['event-banners', 'event-qrs'])
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin', 'instructor']
    )
  )
  with check (
    bucket_id = any (array['event-banners', 'event-qrs'])
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin', 'instructor']
    )
  );

drop policy if exists event_banners_delete on storage.objects;
create policy event_banners_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'event-banners'
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin', 'instructor']
    )
  );

drop policy if exists event_qrs_delete on storage.objects;
create policy event_qrs_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'event-qrs'
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin', 'instructor']
    )
  );

drop policy if exists event_documents_insert on storage.objects;
create policy event_documents_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'event-documents'
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin', 'instructor']
    )
  );

drop policy if exists event_documents_update on storage.objects;
create policy event_documents_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'event-documents'
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin', 'instructor']
    )
  )
  with check (
    bucket_id = 'event-documents'
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin', 'instructor']
    )
  );

drop policy if exists event_documents_delete on storage.objects;
create policy event_documents_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'event-documents'
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin', 'instructor']
    )
  );

notify pgrst, 'reload schema';
