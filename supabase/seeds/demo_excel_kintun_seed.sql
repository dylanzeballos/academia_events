-- ============================================================================
-- Seed demo para probar los informes Excel (kintun)
-- Fecha: 2026-12-19
-- ============================================================================
-- Crea datos de demostración para los 3 Excel:
--   1) Asistencia de clase (informe mensual y por sesión)
--   2) Ingresos de evento (asistentes y check-ins)
--   3) Informe VIP mensual
--
-- Es re-ejecutable: primero borra los datos de demostración previos.
-- Para eliminarlo todo manualmente: supabase/seeds/demo_excel_kintun_cleanup.sql
-- ============================================================================

do $seed$
declare
  v_org    uuid := '36ac27ff-ebdd-48a5-9fb1-c1efb7dbf2f1'; -- kintun
  v_owner  uuid;
  -- usuarios seed
  v_u1 uuid := '5eed0000-0000-4000-8000-000000000101';
  v_u2 uuid := '5eed0000-0000-4000-8000-000000000102';
  v_u3 uuid := '5eed0000-0000-4000-8000-000000000103';
  v_u4 uuid := '5eed0000-0000-4000-8000-000000000104';
  v_u5 uuid := '5eed0000-0000-4000-8000-000000000105';
  v_u6 uuid := '5eed0000-0000-4000-8000-000000000106';
  -- clase y sesiones
  v_class uuid := '5eed0000-0000-4000-8000-000000000201';
  v_class2 uuid := '5eed0000-0000-4000-8000-000000000202';
  v_s1    uuid := '5eed0000-0000-4000-8000-000000000301';
  v_s2    uuid := '5eed0000-0000-4000-8000-000000000302';
  v_s3    uuid := '5eed0000-0000-4000-8000-000000000303';
  v_s4    uuid := '5eed0000-0000-4000-8000-000000000304';
  v_s5    uuid := '5eed0000-0000-4000-8000-000000000305';
  v_s6    uuid := '5eed0000-0000-4000-8000-000000000306';
  v_s7    uuid := '5eed0000-0000-4000-8000-000000000307';
  -- inscripciones / pases VIP
  v_e1 uuid := '5eed0000-0000-4000-8000-000000000801';
  v_e2 uuid := '5eed0000-0000-4000-8000-000000000802';
  v_e3 uuid := '5eed0000-0000-4000-8000-000000000803';
  v_e4 uuid := '5eed0000-0000-4000-8000-000000000804';
  v_e5 uuid := '5eed0000-0000-4000-8000-000000000805';
  v_e6 uuid := '5eed0000-0000-4000-8000-000000000806';
  v_e7 uuid := '5eed0000-0000-4000-8000-000000000807';
  v_e8 uuid := '5eed0000-0000-4000-8000-000000000808';
  v_e9 uuid := '5eed0000-0000-4000-8000-000000000809';
  v_m1 uuid := '5eed0000-0000-4000-8000-000000000a01';
  v_m2 uuid := '5eed0000-0000-4000-8000-000000000a02';
  v_m3 uuid := '5eed0000-0000-4000-8000-000000000a03';
  v_p1 uuid := '5eed0000-0000-4000-8000-000000000901';
  v_p2 uuid := '5eed0000-0000-4000-8000-000000000902';
  v_p3 uuid := '5eed0000-0000-4000-8000-000000000903';
  v_p4 uuid := '5eed0000-0000-4000-8000-000000000904';
  v_p5 uuid := '5eed0000-0000-4000-8000-000000000905';
  v_p6 uuid := '5eed0000-0000-4000-8000-000000000906';
  v_p7 uuid := '5eed0000-0000-4000-8000-000000000907';
  v_p8 uuid := '5eed0000-0000-4000-8000-000000000908';
  v_p9 uuid := '5eed0000-0000-4000-8000-000000000909';
  -- evento / entradas
  v_event uuid := '5eed0000-0000-4000-8000-000000000401';
  v_tt1   uuid := '5eed0000-0000-4000-8000-000000000501';
  v_tt2   uuid := '5eed0000-0000-4000-8000-000000000502';
  v_tt3   uuid := '5eed0000-0000-4000-8000-000000000503';
begin
  -- Limpieza previa (idempotencia)
  delete from public.events
   where organization_id = v_org and slug like 'seed-excel-kintun-%';
  delete from public.dance_classes
   where organization_id = v_org and slug like 'seed-excel-kintun-%';
  delete from public.vip_memberships
   where organization_id = v_org
     and user_id in (v_u1, v_u2, v_u3, v_u4, v_u5, v_u6);
  delete from auth.users
   where id in (v_u1, v_u2, v_u3, v_u4, v_u5, v_u6);

  select user_id into v_owner
    from public.organization_members
   where organization_id = v_org
     and is_active
     and role::text = 'owner'
   limit 1;
  v_owner := coalesce(v_owner, v_u1);

  -- Usuarios demo
  insert into auth.users
    (id, instance_id, aud, role, email, email_confirmed_at,
     raw_app_meta_data, raw_user_meta_data, created_at, updated_at)
  values
    (v_u1, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     'seed.excel.01@demo.local', now(),
     '{"provider":"email","providers":["email"]}'::jsonb,
     '{"first_name":"Ana","last_name":"Rojas Seed"}'::jsonb, now(), now()),
    (v_u2, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     'seed.excel.02@demo.local', now(),
     '{"provider":"email","providers":["email"]}'::jsonb,
     '{"first_name":"Bruno","last_name":"Vargas Seed"}'::jsonb, now(), now()),
    (v_u3, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     'seed.excel.03@demo.local', now(),
     '{"provider":"email","providers":["email"]}'::jsonb,
     '{"first_name":"Carla","last_name":"Flores Seed"}'::jsonb, now(), now()),
    (v_u4, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     'seed.excel.04@demo.local', now(),
     '{"provider":"email","providers":["email"]}'::jsonb,
     '{"first_name":"Diego","last_name":"Mendoza Seed"}'::jsonb, now(), now()),
    (v_u5, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     'seed.excel.05@demo.local', now(),
     '{"provider":"email","providers":["email"]}'::jsonb,
     '{"first_name":"Elena","last_name":"Quispe Seed"}'::jsonb, now(), now()),
    (v_u6, '00000000-0000-0000-0000-000000000000', 'authenticated', 'authenticated',
     'seed.excel.06@demo.local', now(),
     '{"provider":"email","providers":["email"]}'::jsonb,
     '{"first_name":"Fabio","last_name":"Choque Seed"}'::jsonb, now(), now());

  insert into public.profiles (id, first_name, last_name, is_active) values
    (v_u1, 'Ana', 'Rojas Seed', true),
    (v_u2, 'Bruno', 'Vargas Seed', true),
    (v_u3, 'Carla', 'Flores Seed', true),
    (v_u4, 'Diego', 'Mendoza Seed', true),
    (v_u5, 'Elena', 'Quispe Seed', true),
    (v_u6, 'Fabio', 'Choque Seed', true);

  -- Clase demo publicada con 4 sesiones en diciembre 2026
  insert into public.dance_classes
    (id, organization_id, title, slug, description, status, capacity,
     price, price_monthly, currency, timezone, dance_category_id, instructor_id)
  values
    (v_class, v_org, 'DEMO EXCEL · Salsa inicial',
     'seed-excel-kintun-salsa-inicial',
     'Clase de demostración para probar los informes Excel. Se puede borrar.',
     'published', 15, 50, 300, 'BOB', 'America/La_Paz',
     (select odc.dance_category_id
        from public.organization_dance_categories odc
       where odc.organization_id = v_org
       limit 1),
     v_owner);

  -- Segunda clase demo: permite que los alumnos VIP repongan sesiones en
  -- cualquier clase incluida en su pase.
  insert into public.dance_classes
    (id, organization_id, title, slug, description, status, capacity,
     price, price_monthly, currency, timezone, dance_category_id, instructor_id)
  values
    (v_class2, v_org, 'DEMO EXCEL · Bachata intermedio',
     'seed-excel-kintun-bachata-intermedio',
     'Clase de demostración para probar el informe VIP. Se puede borrar.',
     'published', 15, 50, 300, 'BOB', 'America/La_Paz',
     (select dc.id from public.organization_dance_categories odc
        join public.dance_categories dc on dc.id = odc.dance_category_id
       where odc.organization_id = v_org
       order by dc.name
       limit 1),
     v_owner);

  insert into public.dance_class_schedules
    (id, dance_class_id, day_of_week, start_time, end_time, instructor_id, is_active)
  values
    ('5eed0000-0000-4000-8000-0000000002a1', v_class, 2, '19:00', '20:30', v_owner, true),
    ('5eed0000-0000-4000-8000-0000000002a2', v_class, 5, '19:00', '20:30', v_owner, true),
    ('5eed0000-0000-4000-8000-0000000002a3', v_class2, 3, '18:00', '19:30', v_owner, true);

  insert into public.dance_class_sessions
    (id, dance_class_id, session_date, start_at, end_at, status, is_completed)
  values
    (v_s1, v_class, '2026-12-01', '2026-12-01 19:00:00-04', '2026-12-01 20:30:00-04', 'scheduled', true),
    (v_s2, v_class, '2026-12-08', '2026-12-08 19:00:00-04', '2026-12-08 20:30:00-04', 'scheduled', true),
    (v_s3, v_class, '2026-12-15', '2026-12-15 19:00:00-04', '2026-12-15 20:30:00-04', 'scheduled', true),
    (v_s4, v_class, '2026-12-18', '2026-12-18 19:00:00-04', '2026-12-18 20:30:00-04', 'scheduled', false),
    (v_s5, v_class2, '2026-12-02', '2026-12-02 18:00:00-04', '2026-12-02 19:30:00-04', 'scheduled', true),
    (v_s6, v_class2, '2026-12-09', '2026-12-09 18:00:00-04', '2026-12-09 19:30:00-04', 'scheduled', true),
    (v_s7, v_class2, '2026-12-16', '2026-12-16 18:00:00-04', '2026-12-16 19:30:00-04', 'scheduled', true);

  insert into public.class_enrollments (id, dance_class_id, user_id, status) values
    (v_e1, v_class, v_u1, 'active'),
    (v_e2, v_class, v_u2, 'active'),
    (v_e3, v_class, v_u3, 'active'),
    (v_e4, v_class, v_u4, 'active'),
    (v_e5, v_class, v_u5, 'active'),
    (v_e6, v_class, v_u6, 'active'),
    (v_e7, v_class2, v_u1, 'active'),
    (v_e8, v_class2, v_u2, 'active'),
    (v_e9, v_class2, v_u3, 'active');

  -- Asistencias variadas: presente, tarde, ausente y pendientes
  insert into public.attendances
    (id, enrollment_id, session_id, status, recorded_by, recorded_at)
  select gen_random_uuid(), x.enrollment_id, x.session_id, x.status,
         v_owner, s.start_at + interval '45 minutes'
    from (values
      (v_e1, v_s1, 'present'),
      (v_e2, v_s1, 'present'),
      (v_e3, v_s1, 'late'),
      (v_e4, v_s1, 'absent'),
      (v_e5, v_s1, 'present'),
      (v_e1, v_s2, 'present'),
      (v_e2, v_s2, 'absent'),
      (v_e3, v_s2, 'present'),
      (v_e4, v_s2, 'present'),
      (v_e5, v_s2, 'late'),
      (v_e6, v_s2, 'present'),
      (v_e1, v_s3, 'late'),
      (v_e2, v_s3, 'present'),
      (v_e3, v_s3, 'present'),
      (v_e4, v_s3, 'absent'),
      (v_e6, v_s3, 'present'),
      (v_e1, v_s4, 'present'),
      (v_e2, v_s4, 'present'),
      (v_e4, v_s4, 'absent'),
      (v_e5, v_s4, 'present'),
      (v_e6, v_s4, 'absent')
    ) as x(enrollment_id, session_id, status)
    join public.dance_class_sessions s on s.id = x.session_id;

  -- Asistencias de la clase de Bachata para el ejemplo VIP:
  -- Ana: 4 Salsa + 3 Bachata = 7 sesiones asistidas
  -- Bruno: 3 Salsa + 2 Bachata = 5 sesiones asistidas
  -- Carla: 3 Salsa + 1 Bachata = 4 sesiones asistidas
  insert into public.attendances
    (id, enrollment_id, session_id, status, recorded_by, recorded_at)
  select gen_random_uuid(), x.enrollment_id, x.session_id, x.status,
         v_owner, s.start_at + interval '45 minutes'
    from (values
      (v_e7, v_s5, 'present'),
      (v_e7, v_s6, 'present'),
      (v_e7, v_s7, 'late'),
      (v_e8, v_s5, 'present'),
      (v_e8, v_s6, 'late'),
      (v_e8, v_s7, 'absent'),
      (v_e9, v_s5, 'present'),
      (v_e9, v_s6, 'absent')
    ) as x(enrollment_id, session_id, status)
    join public.dance_class_sessions s on s.id = x.session_id;

  -- Membresías VIP y pases VIP activos (para el informe VIP mensual)
  insert into public.vip_memberships
    (id, organization_id, user_id, plan_id, status, price, currency,
     starts_at, ends_at, sessions_count)
  select x.mid, v_org, x.uid, p.id, 'active', p.price, p.currency,
         '2026-12-01', '2027-12-01', p.sessions_count
    from (values (v_m1, v_u1), (v_m2, v_u2), (v_m3, v_u3)) as x(mid, uid)
    cross join lateral (
      select * from public.organization_vip_plans
       where organization_id = v_org and is_active
       limit 1
    ) p;

  insert into public.class_passes
    (id, enrollment_id, starts_at, ends_at, status, session_count, price,
     currency, total_amount, pass_type, vip_membership_id)
  values
    (v_p1, v_e1, '2026-12-01', '2027-12-01', 'active', 0, 0, 'BOB', 0, 'vip',
     (select id from public.vip_memberships where user_id = v_u1 and organization_id = v_org and status = 'active' limit 1)),
    (v_p2, v_e2, '2026-12-01', '2027-12-01', 'active', 0, 0, 'BOB', 0, 'vip',
     (select id from public.vip_memberships where user_id = v_u2 and organization_id = v_org and status = 'active' limit 1)),
    (v_p3, v_e3, '2026-12-01', '2027-12-01', 'active', 0, 0, 'BOB', 0, 'vip',
     (select id from public.vip_memberships where user_id = v_u3 and organization_id = v_org and status = 'active' limit 1)),
    (v_p7, v_e7, '2026-12-01', '2027-12-01', 'active', 0, 0, 'BOB', 0, 'vip',
     (select id from public.vip_memberships where user_id = v_u1 and organization_id = v_org and status = 'active' limit 1)),
    (v_p8, v_e8, '2026-12-01', '2027-12-01', 'active', 0, 0, 'BOB', 0, 'vip',
     (select id from public.vip_memberships where user_id = v_u2 and organization_id = v_org and status = 'active' limit 1)),
    (v_p9, v_e9, '2026-12-01', '2027-12-01', 'active', 0, 0, 'BOB', 0, 'vip',
     (select id from public.vip_memberships where user_id = v_u3 and organization_id = v_org and status = 'active' limit 1)),
    -- Compras de los demas alumnos para probar el ingreso economico:
    -- Diego: 1 sesion comprada (50)
    (v_p4, v_e4, '2026-12-01', '2026-12-31', 'active', 1, 50, 'BOB', 50, 'session', null),
    -- Elena: pase mensual (300)
    (v_p5, v_e5, '2026-12-01', '2026-12-31', 'active', 4, 300, 'BOB', 300, 'monthly', null),
    -- Fabio: 3 sesiones compradas (3 * 50 = 150)
    (v_p6, v_e6, '2026-12-01', '2026-12-31', 'active', 3, 50, 'BOB', 150, 'sessions', null);

  -- Evento demo publicado con 3 tipos de entrada, ventas y check-ins
  insert into public.events
    (id, organization_id, title, slug, description, start_at, end_at, timezone,
     capacity, status, visibility, requires_approval, published_at,
     moderation_status)
  values
    (v_event, v_org, 'DEMO EXCEL · Noche de Salsa',
     'seed-excel-kintun-noche-salsa',
     'Evento de demostración para probar el Excel de ingresos. Se puede borrar.',
     '2026-12-20 20:00:00-04', '2026-12-21 02:00:00-04',
     'America/La_Paz', 100, 'published', 'public', false, now(), 'approved');

  insert into public.ticket_types
    (id, event_id, name, price, currency, quantity, sold_quantity, is_active)
  values
    (v_tt1, v_event, 'Preventa', 30, 'BOB', 50, 3, true),
    (v_tt2, v_event, 'General', 50, 'BOB', 50, 4, true),
    (v_tt3, v_event, 'VIP', 80, 'BOB', 20, 2, true);

  insert into public.orders
    (id, user_id, event_id, order_number, status, subtotal, discount_amount,
     platform_fee, total_amount, currency)
  values
    ('5eed0000-0000-4000-8000-000000000601', v_u1, v_event, 'ORD-SEED-0001', 'paid', 30, 0, 0, 30, 'BOB'),
    ('5eed0000-0000-4000-8000-000000000602', v_u2, v_event, 'ORD-SEED-0002', 'paid', 30, 0, 0, 30, 'BOB'),
    ('5eed0000-0000-4000-8000-000000000603', v_u3, v_event, 'ORD-SEED-0003', 'paid', 30, 0, 0, 30, 'BOB'),
    ('5eed0000-0000-4000-8000-000000000604', v_u4, v_event, 'ORD-SEED-0004', 'paid', 50, 0, 0, 50, 'BOB'),
    ('5eed0000-0000-4000-8000-000000000605', v_u5, v_event, 'ORD-SEED-0005', 'paid', 50, 0, 0, 50, 'BOB'),
    ('5eed0000-0000-4000-8000-000000000606', v_u6, v_event, 'ORD-SEED-0006', 'paid', 50, 0, 0, 50, 'BOB'),
    ('5eed0000-0000-4000-8000-000000000607', v_u1, v_event, 'ORD-SEED-0007', 'paid', 80, 0, 0, 80, 'BOB'),
    ('5eed0000-0000-4000-8000-000000000608', v_u2, v_event, 'ORD-SEED-0008', 'paid', 80, 0, 0, 80, 'BOB'),
    ('5eed0000-0000-4000-8000-000000000609', v_u3, v_event, 'ORD-SEED-0009', 'paid', 50, 0, 0, 50, 'BOB');

  insert into public.tickets
    (id, order_id, ticket_type_id, user_id, ticket_number, status,
     purchased_price, currency, issued_at)
  values
    ('5eed0000-0000-4000-8000-000000000701', '5eed0000-0000-4000-8000-000000000601', v_tt1, v_u1, 'TKT-SEED-0001', 'active', 30, 'BOB', now()),
    ('5eed0000-0000-4000-8000-000000000702', '5eed0000-0000-4000-8000-000000000602', v_tt1, v_u2, 'TKT-SEED-0002', 'used', 30, 'BOB', now()),
    ('5eed0000-0000-4000-8000-000000000703', '5eed0000-0000-4000-8000-000000000603', v_tt1, v_u3, 'TKT-SEED-0003', 'used', 30, 'BOB', now()),
    ('5eed0000-0000-4000-8000-000000000704', '5eed0000-0000-4000-8000-000000000604', v_tt2, v_u4, 'TKT-SEED-0004', 'used', 50, 'BOB', now()),
    ('5eed0000-0000-4000-8000-000000000705', '5eed0000-0000-4000-8000-000000000605', v_tt2, v_u5, 'TKT-SEED-0005', 'active', 50, 'BOB', now()),
    ('5eed0000-0000-4000-8000-000000000706', '5eed0000-0000-4000-8000-000000000606', v_tt2, v_u6, 'TKT-SEED-0006', 'used', 50, 'BOB', now()),
    ('5eed0000-0000-4000-8000-000000000707', '5eed0000-0000-4000-8000-000000000607', v_tt3, v_u1, 'TKT-SEED-0007', 'used', 80, 'BOB', now()),
    ('5eed0000-0000-4000-8000-000000000708', '5eed0000-0000-4000-8000-000000000608', v_tt3, v_u2, 'TKT-SEED-0008', 'active', 80, 'BOB', now()),
    ('5eed0000-0000-4000-8000-000000000709', '5eed0000-0000-4000-8000-000000000609', v_tt2, v_u3, 'TKT-SEED-0009', 'active', 50, 'BOB', now());

  insert into public.check_ins
    (id, ticket_id, event_id, scanned_by_user_id, scanned_at, metadata)
  values
    ('5eed0000-0000-4000-8000-000000000b01', '5eed0000-0000-4000-8000-000000000702', v_event, v_owner,
     '2026-12-20 19:35:00-04', '{"access_point":"Puerta principal"}'::jsonb),
    ('5eed0000-0000-4000-8000-000000000b02', '5eed0000-0000-4000-8000-000000000703', v_event, v_owner,
     '2026-12-20 19:42:00-04', '{"access_point":"Puerta principal"}'::jsonb),
    ('5eed0000-0000-4000-8000-000000000b03', '5eed0000-0000-4000-8000-000000000704', v_event, v_owner,
     '2026-12-20 19:50:00-04', '{"access_point":"Puerta lateral"}'::jsonb),
    ('5eed0000-0000-4000-8000-000000000b04', '5eed0000-0000-4000-8000-000000000706', v_event, v_owner,
     '2026-12-20 20:05:00-04', '{"access_point":"Puerta lateral"}'::jsonb),
    ('5eed0000-0000-4000-8000-000000000b05', '5eed0000-0000-4000-8000-000000000707', v_event, v_owner,
     '2026-12-20 20:15:00-04', '{"access_point":"Acceso VIP"}'::jsonb);
end;
$seed$;
