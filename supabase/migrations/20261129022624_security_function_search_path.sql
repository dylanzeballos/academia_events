-- Endurece el search_path de funciones existentes marcadas por el advisor.
-- Evita ataques de resolución de nombres en funciones SECURITY DEFINER.
-- No cambia cuerpos ni firmas: solo fija el search_path.

alter function public.update_class_location_geo_point()
  set search_path = pg_catalog, public;
alter function public.record_organization_view(uuid, text)
  set search_path = pg_catalog, public;
alter function public.trg_clone_venue_seats()
  set search_path = pg_catalog, public;
alter function public.guard_event_membership()
  set search_path = pg_catalog, public;
alter function public.get_event_seat_map(uuid)
  set search_path = pg_catalog, public;
alter function public.update_event_location_geo_point()
  set search_path = pg_catalog, public;
alter function public.add_seat_row_line(
  uuid, text, text, integer, numeric, numeric, numeric, integer, integer,
  integer[], numeric
) set search_path = pg_catalog, public;
alter function public.fn_notify_upcoming_events()
  set search_path = pg_catalog, public;
alter function public.fn_notify_subscription_expirations()
  set search_path = pg_catalog, public;
alter function public.set_updated_at()
  set search_path = pg_catalog, public;
alter function public.add_seat_row_arc(
  uuid, text, text, integer, numeric, numeric, numeric, numeric, numeric,
  integer, integer
) set search_path = pg_catalog, public;
alter function public.create_event_order(uuid, integer, text[])
  set search_path = pg_catalog, public;
alter function public.fn_notify_upcoming_class_sessions()
  set search_path = pg_catalog, public;
