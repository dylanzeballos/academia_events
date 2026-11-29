-- Storage: documentos de eventos e imágenes de organización.
--
-- ✅ APLICADA (20261129023053). No toca `event-banners` porque el path viejo
--    (`banner_<timestamp>`) requiere que la app se actualice primero; eso vive
--    en 20261129030100_security_storage_event_banners.sql.
--
-- * event-documents: la subida deja de ser "cualquier autenticado" y exige
--   pertenecer a la organización del evento (`<eventId>/reglamento.pdf`).
-- * organization-images: se quitan las policies que permitían a cualquier
--   autenticado subir/editar/borrar imágenes de cualquier organización.
-- * organizaciones y avatares no se tocan: ya estaban restringidos.

drop policy if exists "Subida de documentos autenticada"
  on storage.objects;

drop policy if exists event_documents_insert on storage.objects;
create policy event_documents_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'event-documents'
    and public.is_event_org_member(
      ((storage.foldername(name))[1])::uuid
    )
  );

drop policy if exists event_documents_update on storage.objects;
create policy event_documents_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'event-documents'
    and public.is_event_org_member(
      ((storage.foldername(name))[1])::uuid
    )
  )
  with check (
    bucket_id = 'event-documents'
    and public.is_event_org_member(
      ((storage.foldername(name))[1])::uuid
    )
  );

drop policy if exists event_documents_delete on storage.objects;
create policy event_documents_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'event-documents'
    and public.is_event_org_member(
      ((storage.foldername(name))[1])::uuid
    )
  );

drop policy if exists "Authenticated users can upload organization images"
  on storage.objects;
drop policy if exists "Authenticated users can update organization images"
  on storage.objects;
drop policy if exists "Authenticated users can delete organization images"
  on storage.objects;

drop policy if exists organization_images_insert on storage.objects;
create policy organization_images_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'organization-images'
    and public.is_org_member(((storage.foldername(name))[1])::uuid)
  );

drop policy if exists organization_images_update on storage.objects;
create policy organization_images_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'organization-images'
    and public.is_org_member(((storage.foldername(name))[1])::uuid)
  )
  with check (
    bucket_id = 'organization-images'
    and public.is_org_member(((storage.foldername(name))[1])::uuid)
  );

drop policy if exists organization_images_delete on storage.objects;
create policy organization_images_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'organization-images'
    and public.is_org_member(((storage.foldername(name))[1])::uuid)
  );
