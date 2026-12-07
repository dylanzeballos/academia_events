-- =====================================================
-- 1. Reemplazar register_event_check_in (sin puertas)
-- =====================================================
BEGIN;

DROP FUNCTION IF EXISTS public.register_event_check_in(text, uuid, text, uuid);

CREATE OR REPLACE FUNCTION public.register_event_check_in(
  p_token_hash text,
  p_event_id uuid,
  p_device_id text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'pg_catalog', 'public', 'auth', 'private'
AS $function$
declare
  v_qr record;
  v_ticket record;
  v_ticket_type record;
  v_event record;
  v_checked_in boolean;
  v_attendee_name text;
begin
  select * into v_qr from public.ticket_qr_codes where token_hash = p_token_hash;
  if not found then
    return jsonb_build_object('success', false, 'reason', 'QR no reconocido');
  end if;
  if not v_qr.is_active then
    return jsonb_build_object('success', false, 'reason', 'El QR fue desactivado');
  end if;
  if v_qr.expires_at is not null and v_qr.expires_at < now() then
    return jsonb_build_object('success', false, 'reason', 'El QR ha expirado');
  end if;

  select * into v_ticket from public.tickets where id = v_qr.ticket_id for update;
  if not found then
    return jsonb_build_object('success', false, 'reason', 'El ticket no existe');
  end if;
  if v_ticket.status <> 'active' then
    return jsonb_build_object('success', false, 'reason', 'El ticket no está activo');
  end if;

  if exists (select 1 from public.orders o
             where o.id = v_ticket.order_id and o.status not in ('paid', 'completed')) then
    return jsonb_build_object('success', false, 'reason', 'El pago del ticket no está confirmado');
  end if;

  select * into v_ticket_type from public.ticket_types where id = v_ticket.ticket_type_id;
  if found and v_ticket_type.event_id <> p_event_id then
    return jsonb_build_object('success', false, 'reason', 'El ticket no pertenece a este evento');
  end if;

  select * into v_event from public.events where id = p_event_id;
  if not found then
    return jsonb_build_object('success', false, 'reason', 'El evento no existe');
  end if;

  if not exists (select 1 from public.organization_members om
                 where om.organization_id = v_event.organization_id
                   and om.user_id = auth.uid()
                   and om.is_active
                   and om.role::text in ('owner', 'admin', 'manager', 'instructor', 'check_in_staff')) then
    return jsonb_build_object('success', false, 'reason', 'No tienes autorización para escanear este evento');
  end if;

  select coalesce(nullif(trim(concat(p.first_name, ' ', p.last_name)), ''), 'Asistente')
    into v_attendee_name
    from public.profiles p where p.id = v_ticket.user_id;

  select exists (select 1 from public.check_ins where ticket_id = v_qr.ticket_id) into v_checked_in;
  if v_checked_in then
    return jsonb_build_object('success', false, 'reason', 'Este ticket ya fue utilizado');
  end if;

  insert into public.check_ins (ticket_id, event_id, scanned_by_user_id, device_id, metadata)
  values (
    v_qr.ticket_id, p_event_id, auth.uid(), p_device_id,
    jsonb_build_object('order_id', v_ticket.order_id, 'ticket_number', v_ticket.ticket_number)
  )
  on conflict (ticket_id) do nothing
  returning true into v_checked_in;

  if not v_checked_in then
    return jsonb_build_object('success', false, 'reason', 'Este ticket ya fue utilizado');
  end if;

  update public.tickets set status = 'used', updated_at = now() where id = v_ticket.id;

  return jsonb_build_object(
    'success', true,
    'ticket_number', v_ticket.ticket_number,
    'event_title', v_event.title,
    'attendee_name', v_attendee_name,
    'checked_in_at', now()
  );
end;
$function$;

GRANT EXECUTE ON FUNCTION public.register_event_check_in(text, uuid, text) TO authenticated;

COMMIT;


-- =====================================================
-- 2. Eliminar la columna y las tablas de accesos
-- =====================================================
ALTER TABLE public.check_ins DROP COLUMN access_point_id;
DROP TABLE public.event_access_point_staff;
DROP TABLE public.event_access_points;


-- =====================================================
-- 3. (Solo si lo corriste) Corregir cupos de butacas
-- =====================================================
UPDATE public.ticket_types tt
SET quantity = s.total
FROM (
  SELECT event_id, count(*) AS total
  FROM public.event_seats
  WHERE is_blocked = false
  GROUP BY event_id
) s
WHERE tt.event_id = s.event_id
  AND tt.name ILIKE 'butaca%';