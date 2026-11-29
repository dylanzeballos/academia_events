-- Fase 2 de seguridad: habilita RLS en las tablas que estaban abiertas.
--
-- ✅ APLICADA en el proyecto (versión 20261129022055). Verificada con pruebas
--    de rol anon/authenticated: lectura pública OK, escritura solo staff,
--    tickets/pases/check-ins aislados por dueño u organización.
--
-- Requiere haber aplicado 20261129022011_security_hardening_phase1.sql.
-- La limpieza de índices y el ajuste `(select auth.uid())` viven en
-- 20261129022334_security_rls_phase2_cleanup.sql.
--
-- Criterio:
--   * Lectura pública: catálogo (clases publicadas, horarios activos,
--     categorías, geografía, planes activos, perfiles).
--   * Escritura: solo staff de la organización dueña (owner/admin/instructor)
--     o admin de plataforma. Las tablas de dinero/entradas quedan solo lectura
--     para el cliente: las llenan RPCs/Edge Functions con service role.

-- ─────────────────────────────────────────────────────────────────────────────
-- Helpers (security definer: evitan recursión de RLS)
-- ─────────────────────────────────────────────────────────────────────────────
create or replace function private.has_org_role(p_org uuid, p_roles text[])
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select exists (
    select 1
      from public.organization_members m
     where m.organization_id = p_org
       and m.user_id = auth.uid()
       and m.is_active = true
       and m.role::text = any (p_roles)
  );
$$;

create or replace function private.class_org_id(p_class uuid)
returns uuid
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select organization_id from public.dance_classes where id = p_class;
$$;

create or replace function private.event_org_id(p_event uuid)
returns uuid
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select organization_id from public.events where id = p_event;
$$;

create or replace function private.ticket_type_org(p_ticket_type uuid)
returns uuid
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select e.organization_id
    from public.ticket_types tt
    join public.events e on e.id = tt.event_id
   where tt.id = p_ticket_type;
$$;

create or replace function private.ticket_org(p_ticket uuid)
returns uuid
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select private.ticket_type_org(t.ticket_type_id)
    from public.tickets t
   where t.id = p_ticket;
$$;

create or replace function private.owns_ticket(p_ticket uuid)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select exists (
    select 1 from public.tickets
     where id = p_ticket and user_id = auth.uid()
  );
$$;

create or replace function private.class_pass_org(p_pass uuid)
returns uuid
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select private.class_org_id(ce.dance_class_id)
    from public.class_passes cp
    join public.class_enrollments ce on ce.id = cp.enrollment_id
   where cp.id = p_pass;
$$;

create or replace function private.class_pass_owner(p_pass uuid)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select exists (
    select 1
      from public.class_passes cp
      join public.class_enrollments ce on ce.id = cp.enrollment_id
     where cp.id = p_pass
       and ce.user_id = auth.uid()
  );
$$;

create or replace function private.class_ticket_org(p_ticket uuid)
returns uuid
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select private.class_pass_org(cst.class_pass_id)
    from public.class_session_tickets cst
   where cst.id = p_ticket;
$$;

create or replace function private.class_ticket_owner(p_ticket uuid)
returns boolean
language sql
stable
security definer
set search_path = pg_catalog, public
as $$
  select exists (
    select 1
      from public.class_session_tickets cst
     where cst.id = p_ticket
       and private.class_pass_owner(cst.class_pass_id)
  );
$$;

revoke all on function private.has_org_role(uuid, text[]) from PUBLIC;
revoke all on function private.class_org_id(uuid) from PUBLIC;
revoke all on function private.event_org_id(uuid) from PUBLIC;
revoke all on function private.ticket_type_org(uuid) from PUBLIC;
revoke all on function private.ticket_org(uuid) from PUBLIC;
revoke all on function private.owns_ticket(uuid) from PUBLIC;
revoke all on function private.class_pass_org(uuid) from PUBLIC;
revoke all on function private.class_pass_owner(uuid) from PUBLIC;
revoke all on function private.class_ticket_org(uuid) from PUBLIC;
revoke all on function private.class_ticket_owner(uuid) from PUBLIC;

grant execute on function private.has_org_role(uuid, text[]) to authenticated;
grant execute on function private.class_org_id(uuid) to authenticated;
grant execute on function private.event_org_id(uuid) to authenticated;
grant execute on function private.ticket_type_org(uuid) to authenticated;
grant execute on function private.ticket_org(uuid) to authenticated;
grant execute on function private.owns_ticket(uuid) to authenticated;
grant execute on function private.class_pass_org(uuid) to authenticated;
grant execute on function private.class_pass_owner(uuid) to authenticated;
grant execute on function private.class_ticket_org(uuid) to authenticated;
grant execute on function private.class_ticket_owner(uuid) to authenticated;

-- ─────────────────────────────────────────────────────────────────────────────
-- profiles
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.profiles enable row level security;

create policy profiles_read_all on public.profiles
  for select to anon, authenticated using (true);

create policy profiles_insert_own on public.profiles
  for insert to authenticated with check (id = auth.uid());

create policy profiles_update_own on public.profiles
  for update to authenticated
  using (id = auth.uid())
  with check (id = auth.uid());

-- ─────────────────────────────────────────────────────────────────────────────
-- organizations
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.organizations enable row level security;

create policy organizations_public_read on public.organizations
  for select to anon, authenticated
  using (is_active = true and deleted_at is null);

create policy organizations_member_read on public.organizations
  for select to authenticated
  using (public.is_org_member(id) or private.is_platform_admin());

create policy organizations_staff_update on public.organizations
  for update to authenticated
  using (
    private.has_org_role(id, array['owner', 'admin'])
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(id, array['owner', 'admin'])
    or private.is_platform_admin()
  );

-- ─────────────────────────────────────────────────────────────────────────────
-- organization_members
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.organization_members enable row level security;

create policy organization_members_read on public.organization_members
  for select to authenticated
  using (
    user_id = auth.uid()
    or public.is_org_member(organization_id)
    or private.is_platform_admin()
  );

create policy organization_members_insert on public.organization_members
  for insert to authenticated
  with check (
    private.has_org_role(organization_id, array['owner', 'admin'])
    or private.is_platform_admin()
  );

create policy organization_members_update on public.organization_members
  for update to authenticated
  using (
    private.has_org_role(organization_id, array['owner', 'admin'])
    or private.is_platform_admin()
  )
  with check (
    private.has_org_role(organization_id, array['owner', 'admin'])
    or private.is_platform_admin()
  );

create policy organization_members_delete on public.organization_members
  for delete to authenticated
  using (
    private.has_org_role(organization_id, array['owner', 'admin'])
    or private.is_platform_admin()
  );

-- ─────────────────────────────────────────────────────────────────────────────
-- dance_classes
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.dance_classes enable row level security;

create policy dance_classes_public_read on public.dance_classes
  for select to anon, authenticated using (status = 'published');

create policy dance_classes_member_read on public.dance_classes
  for select to authenticated
  using (public.is_org_member(organization_id) or private.is_platform_admin());

create policy dance_classes_staff_write on public.dance_classes
  for all to authenticated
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

-- ─────────────────────────────────────────────────────────────────────────────
-- dance_class_schedules
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.dance_class_schedules enable row level security;

create policy dance_class_schedules_public_read
  on public.dance_class_schedules
  for select to anon, authenticated
  using (
    is_active = true
    and exists (
      select 1 from public.dance_classes dc
       where dc.id = dance_class_id and dc.status = 'published'
    )
  );

create policy dance_class_schedules_staff_write
  on public.dance_class_schedules
  for all to authenticated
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
-- dance_class_sessions
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.dance_class_sessions enable row level security;

create policy dance_class_sessions_public_read
  on public.dance_class_sessions
  for select to anon, authenticated
  using (
    exists (
      select 1 from public.dance_classes dc
       where dc.id = dance_class_id and dc.status = 'published'
    )
  );

create policy dance_class_sessions_staff_write
  on public.dance_class_sessions
  for all to authenticated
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
-- Tablas auxiliares de clases
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.dance_class_categories enable row level security;
alter table public.dance_class_locations enable row level security;

create policy dance_class_categories_read on public.dance_class_categories
  for select to anon, authenticated using (true);
create policy dance_class_categories_write on public.dance_class_categories
  for all to authenticated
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

create policy dance_class_locations_read on public.dance_class_locations
  for select to anon, authenticated using (true);
create policy dance_class_locations_write on public.dance_class_locations
  for all to authenticated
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
-- Catálogo: categorías, planes, geografía
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.dance_categories enable row level security;
create policy dance_categories_read on public.dance_categories
  for select to anon, authenticated using (true);
create policy dance_categories_admin_write on public.dance_categories
  for all to authenticated
  using (private.is_platform_admin())
  with check (private.is_platform_admin());

alter table public.event_categories enable row level security;
create policy event_categories_read on public.event_categories
  for select to anon, authenticated using (is_active = true);
create policy event_categories_admin_read on public.event_categories
  for select to authenticated using (private.is_platform_admin());
create policy event_categories_admin_write on public.event_categories
  for all to authenticated
  using (private.is_platform_admin())
  with check (private.is_platform_admin());

alter table public.event_dance_categories enable row level security;
create policy event_dance_categories_read on public.event_dance_categories
  for select to anon, authenticated using (true);
create policy event_dance_categories_write on public.event_dance_categories
  for all to authenticated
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

alter table public.subscription_plans enable row level security;
create policy subscription_plans_read on public.subscription_plans
  for select to anon, authenticated using (is_active = true);
create policy subscription_plans_admin_read on public.subscription_plans
  for select to authenticated using (private.is_platform_admin());
create policy subscription_plans_admin_write on public.subscription_plans
  for all to authenticated
  using (private.is_platform_admin())
  with check (private.is_platform_admin());

alter table public.cities enable row level security;
alter table public.departments enable row level security;
alter table public.provinces enable row level security;
alter table public.municipalities enable row level security;

create policy cities_read on public.cities
  for select to anon, authenticated using (true);
create policy departments_read on public.departments
  for select to anon, authenticated using (true);
create policy provinces_read on public.provinces
  for select to anon, authenticated using (true);
create policy municipalities_read on public.municipalities
  for select to anon, authenticated using (true);

-- ─────────────────────────────────────────────────────────────────────────────
-- Entradas / pases: solo lectura del dueño o staff de la organización
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.tickets enable row level security;
create policy tickets_owner_read on public.tickets
  for select to authenticated using (user_id = auth.uid());
create policy tickets_staff_read on public.tickets
  for select to authenticated
  using (
    private.has_org_role(
      private.ticket_type_org(ticket_type_id),
      array['owner', 'admin', 'instructor', 'check_in_staff']
    )
    or private.is_platform_admin()
  );

alter table public.ticket_qr_codes enable row level security;
create policy ticket_qr_codes_owner_read on public.ticket_qr_codes
  for select to authenticated using (private.owns_ticket(ticket_id));
create policy ticket_qr_codes_staff_read on public.ticket_qr_codes
  for select to authenticated
  using (
    private.has_org_role(
      private.ticket_org(ticket_id),
      array['owner', 'admin', 'instructor', 'check_in_staff']
    )
    or private.is_platform_admin()
  );

alter table public.class_passes enable row level security;
create policy class_passes_owner_read on public.class_passes
  for select to authenticated using (private.class_pass_owner(id));
create policy class_passes_staff_read on public.class_passes
  for select to authenticated
  using (
    private.has_org_role(
      private.class_pass_org(id),
      array['owner', 'admin', 'instructor', 'check_in_staff']
    )
    or private.is_platform_admin()
  );

alter table public.class_session_tickets enable row level security;
create policy class_session_tickets_owner_read
  on public.class_session_tickets
  for select to authenticated using (private.class_pass_owner(class_pass_id));
create policy class_session_tickets_staff_read
  on public.class_session_tickets
  for select to authenticated
  using (
    private.has_org_role(
      private.class_pass_org(class_pass_id),
      array['owner', 'admin', 'instructor', 'check_in_staff']
    )
    or private.is_platform_admin()
  );

alter table public.class_ticket_qr_codes enable row level security;
create policy class_ticket_qr_codes_owner_read
  on public.class_ticket_qr_codes
  for select to authenticated using (private.class_ticket_owner(id));
create policy class_ticket_qr_codes_staff_read
  on public.class_ticket_qr_codes
  for select to authenticated
  using (
    private.has_org_role(
      private.class_ticket_org(id),
      array['owner', 'admin', 'instructor', 'check_in_staff']
    )
    or private.is_platform_admin()
  );

-- ─────────────────────────────────────────────────────────────────────────────
-- Check-ins (los escribe el RPC de check-in)
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.check_ins enable row level security;
create policy check_ins_staff_read on public.check_ins
  for select to authenticated
  using (
    private.has_org_role(
      private.event_org_id(event_id),
      array['owner', 'admin', 'instructor', 'check_in_staff']
    )
    or private.is_platform_admin()
  );

-- ─────────────────────────────────────────────────────────────────────────────
-- Favoritos y comisiones
-- ─────────────────────────────────────────────────────────────────────────────
alter table public.event_favorites enable row level security;
create policy event_favorites_owner_read on public.event_favorites
  for select to authenticated using (user_id = auth.uid());
create policy event_favorites_owner_insert on public.event_favorites
  for insert to authenticated with check (user_id = auth.uid());
create policy event_favorites_owner_delete on public.event_favorites
  for delete to authenticated using (user_id = auth.uid());

alter table public.platform_fees enable row level security;
create policy platform_fees_admin_read on public.platform_fees
  for select to authenticated using (private.is_platform_admin());
create policy platform_fees_admin_write on public.platform_fees
  for all to authenticated
  using (private.is_platform_admin())
  with check (private.is_platform_admin());

-- ─────────────────────────────────────────────────────────────────────────────
-- Índices para que las políticas y los embeds no degraden las consultas
-- ─────────────────────────────────────────────────────────────────────────────
create index if not exists idx_org_members_org_user_active
  on public.organization_members (organization_id, user_id)
  where is_active;
create index if not exists idx_dance_classes_organization
  on public.dance_classes (organization_id);
create index if not exists idx_dance_class_schedules_class
  on public.dance_class_schedules (dance_class_id);
create index if not exists idx_dance_class_sessions_class
  on public.dance_class_sessions (dance_class_id);
create index if not exists idx_events_organization
  on public.events (organization_id);
create index if not exists idx_ticket_types_event
  on public.ticket_types (event_id);
create index if not exists idx_tickets_user
  on public.tickets (user_id);
create index if not exists idx_class_enrollments_user
  on public.class_enrollments (user_id);
create index if not exists idx_class_passes_enrollment
  on public.class_passes (enrollment_id);
create index if not exists idx_class_session_tickets_pass
  on public.class_session_tickets (class_pass_id);
create index if not exists idx_check_ins_event
  on public.check_ins (event_id);
create index if not exists idx_event_dance_categories_event
  on public.event_dance_categories (event_id);

notify pgrst, 'reload schema';
