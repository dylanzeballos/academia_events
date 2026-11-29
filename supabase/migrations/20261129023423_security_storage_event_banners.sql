-- Storage: event-banners.
--
-- ✅ APLICADA (versión 20261129023423).
--
-- La subida/edición usa el nuevo path `<eventId>/banner` y las policies
-- `event_files_insert` / `event_files_update`, que validan
-- `is_event_org_member(foldername[1])`. Se eliminaron las policies genéricas
-- que permitían a cualquier autenticado subir/editar banners.
--
-- ⚠️  Las versiones del APK anteriores a este cambio suben a
--     `banner_<timestamp>` y ya no podrán crear eventos con portada.

drop policy if exists "Permitir subida a usuarios autenticados"
  on storage.objects;
drop policy if exists "Permitir actualizacion a usuarios autenticados"
  on storage.objects;

drop policy if exists "Organization members can upload event banners"
  on storage.objects;
drop policy if exists "Organization members can update event banners"
  on storage.objects;
drop policy if exists "Organization members can delete event banners"
  on storage.objects;

drop policy if exists event_banners_delete on storage.objects;
create policy event_banners_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'event-banners'
    and public.is_event_org_member(
      ((storage.foldername(name))[1])::uuid
    )
  );
