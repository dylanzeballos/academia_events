-- ============================================================================
-- Cleanup del seed demo para los Excel (kintun)
-- Fecha: 2026-12-19
-- Borra solo los datos creados por demo_excel_kintun_seed.sql
-- ============================================================================

begin;

delete from public.events
 where organization_id = '36ac27ff-ebdd-48a5-9fb1-c1efb7dbf2f1'
   and slug like 'seed-excel-kintun-%';

delete from public.dance_classes
 where organization_id = '36ac27ff-ebdd-48a5-9fb1-c1efb7dbf2f1'
   and slug like 'seed-excel-kintun-%';

delete from public.vip_memberships
 where organization_id = '36ac27ff-ebdd-48a5-9fb1-c1efb7dbf2f1'
   and user_id in (
     '5eed0000-0000-4000-8000-000000000101',
     '5eed0000-0000-4000-8000-000000000102',
     '5eed0000-0000-4000-8000-000000000103',
     '5eed0000-0000-4000-8000-000000000104',
     '5eed0000-0000-4000-8000-000000000105',
     '5eed0000-0000-4000-8000-000000000106'
   );

delete from auth.users
 where id in (
   '5eed0000-0000-4000-8000-000000000101',
   '5eed0000-0000-4000-8000-000000000102',
   '5eed0000-0000-4000-8000-000000000103',
   '5eed0000-0000-4000-8000-000000000104',
   '5eed0000-0000-4000-8000-000000000105',
   '5eed0000-0000-4000-8000-000000000106'
 );

commit;
