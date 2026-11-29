-- Permisos por rol: el instructor solo ve y toma asistencia.
--
-- Regla:
--   * owner/admin: todo dentro de la organización.
--   * instructor: lectura de clases, horarios, sesiones, eventos y reportes;
--     puede escanear/registrar asistencia de cualquier clase o evento de la
--     academia, pero no crear/editar/eliminar nada.
--   * check_in_staff: igual que instructor para lectura y check-in.
--   * member: solo lectura.
--
-- Afecta RLS, RPCs de escritura y policies de Storage.

-- ─────────────────────────────────────────────────────────────────────────────
-- RPCs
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
         and m.role in ('owner', 'admin')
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
              and m.role::text in (
                'owner', 'admin', 'instructor', 'check_in_staff'
              )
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

-- ─────────────────────────────────────────────────────────────────────────────
-- Clases: escritura solo owner/admin; lectura para cualquier miembro
-- ─────────────────────────────────────────────────────────────────────────────
alter policy dance_classes_staff_write on public.dance_classes
  using (
    private.has_org_role(organization_id, array['owner', 'admin'])
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(organization_id, array['owner', 'admin'])
    or private.is_platform_admin()
  );

alter policy dance_class_schedules_staff_write on public.dance_class_schedules
  using (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  );

alter policy dance_class_sessions_staff_write on public.dance_class_sessions
  using (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  );

alter policy dance_class_categories_write on public.dance_class_categories
  using (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  );

alter policy dance_class_locations_write on public.dance_class_locations
  using (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.class_org_id(dance_class_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  );

drop policy if exists dance_class_schedules_member_read
  on public.dance_class_schedules;
create policy dance_class_schedules_member_read
  on public.dance_class_schedules
  for select to authenticated
  using (
    public.is_org_member(private.class_org_id(dance_class_id))
    or private.is_platform_admin()
  );

drop policy if exists dance_class_sessions_member_read
  on public.dance_class_sessions;
create policy dance_class_sessions_member_read
  on public.dance_class_sessions
  for select to authenticated
  using (
    public.is_org_member(private.class_org_id(dance_class_id))
    or private.is_platform_admin()
  );

-- ─────────────────────────────────────────────────────────────────────────────
-- Eventos: escritura solo owner/admin (lectura se mantiene para miembros)
-- ─────────────────────────────────────────────────────────────────────────────
drop policy if exists "Miembros pueden crear eventos" on public.events;
drop policy if exists events_insert on public.events;
create policy events_insert on public.events
  for insert to authenticated
  with check (
    private.has_org_role(organization_id, array['owner', 'admin'])
    or private.is_platform_admin()
  );

alter policy events_update on public.events
  using (
    private.has_org_role(organization_id, array['owner', 'admin'])
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(organization_id, array['owner', 'admin'])
    or private.is_platform_admin()
  );

alter policy "Permitir eliminar eventos a organizadores" on public.events
  using (
    private.has_org_role(organization_id, array['owner', 'admin'])
    or private.is_platform_admin()
  );

alter policy event_dance_categories_write on public.event_dance_categories
  using (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  );

-- ─────────────────────────────────────────────────────────────────────────────
-- Tickets, ubicaciones e imágenes de eventos
-- ─────────────────────────────────────────────────────────────────────────────
drop policy if exists "Insertar tipos de tickets" on public.ticket_types;
alter policy ticket_types_manage on public.ticket_types
  using (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  );

drop policy if exists "Insertar ubicacion de evento" on public.event_locations;
alter policy event_locations_manage on public.event_locations
  using (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  );

drop policy if exists "Insertar imagenes de evento" on public.event_images;
alter policy event_images_manage on public.event_images
  using (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin']
    )
    or private.is_platform_admin()
  );

-- Las butacas solo se tocan por RPCs con security definer.
revoke insert, update, delete on public.event_seats from authenticated;
drop policy if exists "Permitir insercion en event_seats"
  on public.event_seats;
drop policy if exists "Permitir actualizacion en event_seats"
  on public.event_seats;

-- ─────────────────────────────────────────────────────────────────────────────
-- Imágenes de organización
-- ─────────────────────────────────────────────────────────────────────────────
drop policy if exists "Authenticated users can insert organization images"
  on public.organization_images;
drop policy if exists "Authenticated users can update organization images"
  on public.organization_images;
drop policy if exists "Authenticated users can delete organization images"
  on public.organization_images;

drop policy if exists organization_images_staff_write
  on public.organization_images;
create policy organization_images_staff_write
  on public.organization_images
  for all to authenticated
  using (
    private.has_org_role(organization_id, array['owner', 'admin'])
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(organization_id, array['owner', 'admin'])
    or private.is_platform_admin()
  );

-- ─────────────────────────────────────────────────────────────────────────────
-- Storage: banners, QRs, documentos, logos e imágenes solo owner/admin
-- ─────────────────────────────────────────────────────────────────────────────
drop policy if exists event_files_insert on storage.objects;
create policy event_files_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = any (array['event-banners', 'event-qrs'])
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin']
    )
  );

drop policy if exists event_files_update on storage.objects;
create policy event_files_update on storage.objects
  for update to authenticated
  using (
    bucket_id = any (array['event-banners', 'event-qrs'])
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin']
    )
  )
  with check (
    bucket_id = any (array['event-banners', 'event-qrs'])
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin']
    )
  );

drop policy if exists "Organization members can upload event QR codes"
  on storage.objects;
drop policy if exists "Organization members can update event QR codes"
  on storage.objects;
drop policy if exists "Organization members can delete event QR codes"
  on storage.objects;

drop policy if exists event_banners_delete on storage.objects;
create policy event_banners_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'event-banners'
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin']
    )
  );

drop policy if exists event_qrs_delete on storage.objects;
create policy event_qrs_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'event-qrs'
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin']
    )
  );

drop policy if exists event_documents_insert on storage.objects;
create policy event_documents_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'event-documents'
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin']
    )
  );

drop policy if exists event_documents_update on storage.objects;
create policy event_documents_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'event-documents'
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin']
    )
  )
  with check (
    bucket_id = 'event-documents'
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin']
    )
  );

drop policy if exists event_documents_delete on storage.objects;
create policy event_documents_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'event-documents'
    and private.has_org_role(
      private.event_org_id(((storage.foldername(name))[1])::uuid),
      array['owner', 'admin']
    )
  );

drop policy if exists organization_images_insert on storage.objects;
create policy organization_images_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'organization-images'
    and private.has_org_role(
      ((storage.foldername(name))[1])::uuid,
      array['owner', 'admin']
    )
  );

drop policy if exists organization_images_update on storage.objects;
create policy organization_images_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'organization-images'
    and private.has_org_role(
      ((storage.foldername(name))[1])::uuid,
      array['owner', 'admin']
    )
  )
  with check (
    bucket_id = 'organization-images'
    and private.has_org_role(
      ((storage.foldername(name))[1])::uuid,
      array['owner', 'admin']
    )
  );

drop policy if exists organization_images_delete on storage.objects;
create policy organization_images_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'organization-images'
    and private.has_org_role(
      ((storage.foldername(name))[1])::uuid,
      array['owner', 'admin']
    )
  );

drop policy if exists "Organization members can upload logos"
  on storage.objects;
drop policy if exists "Organization members can update logos"
  on storage.objects;
drop policy if exists "Organization members can delete logos"
  on storage.objects;

drop policy if exists organization_logos_insert on storage.objects;
create policy organization_logos_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'organization-logos'
    and private.has_org_role(
      ((storage.foldername(name))[1])::uuid,
      array['owner', 'admin']
    )
  );

drop policy if exists organization_logos_update on storage.objects;
create policy organization_logos_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'organization-logos'
    and private.has_org_role(
      ((storage.foldername(name))[1])::uuid,
      array['owner', 'admin']
    )
  )
  with check (
    bucket_id = 'organization-logos'
    and private.has_org_role(
      ((storage.foldername(name))[1])::uuid,
      array['owner', 'admin']
    )
  );

drop policy if exists organization_logos_delete on storage.objects;
create policy organization_logos_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'organization-logos'
    and private.has_org_role(
      ((storage.foldername(name))[1])::uuid,
      array['owner', 'admin']
    )
  );

notify pgrst, 'reload schema';
