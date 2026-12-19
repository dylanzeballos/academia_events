-- ============================================================================
-- Pase VIP: clases incluidas en lugar de ritmos
-- Fecha: 2026-12-19
-- ============================================================================
-- - Nueva tabla organization_vip_plan_classes (plan_id, dance_class_id).
-- - Migra las selecciones actuales por ritmo a sus clases equivalentes.
-- - quote_vip_membership y purchase_vip_for_user filtran por clase.
-- ============================================================================

create table if not exists public.organization_vip_plan_classes (
  plan_id        uuid not null
    references public.organization_vip_plans(id) on delete cascade,
  dance_class_id uuid not null
    references public.dance_classes(id) on delete cascade,
  primary key (plan_id, dance_class_id)
);

comment on table public.organization_vip_plan_classes is
  'Clases publicadas incluidas en el Pase VIP de una organización.';

alter table public.organization_vip_plan_classes enable row level security;

drop policy if exists org_vip_plan_classes_select
  on public.organization_vip_plan_classes;
create policy org_vip_plan_classes_select
  on public.organization_vip_plan_classes
  for select to anon, authenticated
  using (true);

drop policy if exists org_vip_plan_classes_write
  on public.organization_vip_plan_classes;
create policy org_vip_plan_classes_write
  on public.organization_vip_plan_classes
  for all to authenticated
  using (
    exists (
      select 1
      from public.organization_vip_plans p
      join public.organization_members m
        on m.organization_id = p.organization_id
      where p.id = organization_vip_plan_classes.plan_id
        and m.user_id = (select auth.uid())
        and m.is_active
        and m.role::text in ('owner', 'admin', 'manager')
    )
  )
  with check (
    exists (
      select 1
      from public.organization_vip_plans p
      join public.organization_members m
        on m.organization_id = p.organization_id
      where p.id = organization_vip_plan_classes.plan_id
        and m.user_id = (select auth.uid())
        and m.is_active
        and m.role::text in ('owner', 'admin', 'manager')
    )
  );

revoke insert, update, delete on public.organization_vip_plan_classes
  from anon, authenticated;
grant select on public.organization_vip_plan_classes to anon, authenticated;
grant insert, delete on public.organization_vip_plan_classes to authenticated;

-- Conserva la configuración vigente: cada ritmo seleccionado pasa a incluir
-- todas las clases de ese ritmo en la academia.
insert into public.organization_vip_plan_classes (plan_id, dance_class_id)
select distinct pc.plan_id, dc.id
  from public.organization_vip_plan_categories pc
  join public.organization_vip_plans p on p.id = pc.plan_id
  join public.dance_classes dc
    on dc.organization_id = p.organization_id
   and dc.dance_category_id = pc.dance_category_id
on conflict do nothing;

create or replace function public.quote_vip_membership(
  p_organization_id uuid,
  p_user_id         uuid default null
)
returns jsonb
language plpgsql
stable
security definer
set search_path = pg_catalog, public
as $fn$
declare
  v_plan      record;
  v_classes   jsonb;
  v_class_ids jsonb;
  v_count     integer;
  v_uid       uuid := coalesce(p_user_id, auth.uid());
begin
  select * into v_plan
    from public.organization_vip_plans
   where organization_id = p_organization_id
     and is_active;

  if not found then
    return jsonb_build_object('success', false, 'reason', 'La organización no ofrece pase VIP');
  end if;

  if v_uid is not null and exists (
    select 1
      from public.vip_memberships vm
     where vm.organization_id = p_organization_id
       and vm.user_id = v_uid
       and vm.status = 'active'
       and vm.ends_at >= current_date
       and (
         vm.sessions_count <= 0
         or vm.sessions_count > (
           select count(*)
             from public.class_session_tickets cst
             join public.class_passes cp on cp.id = cst.class_pass_id
            where cp.vip_membership_id = vm.id
              and cst.status = 'used'
         )
       )
  ) then
    return jsonb_build_object('success', false, 'reason', 'Ya tienes un pase VIP activo');
  end if;

  select coalesce(jsonb_agg(
           jsonb_build_object(
             'id', c.id,
             'title', c.title,
             'price_per_session', c.price,
             'price_monthly', c.price_monthly,
             'category_id', c.dance_category_id
           ) order by c.title), '[]'::jsonb), count(*)
    into v_classes, v_count
    from public.dance_classes c
   where c.organization_id = p_organization_id
     and c.status = 'published'::public.class_status
     and (
       v_plan.includes_all_classes
       or c.id in (
         select dance_class_id
           from public.organization_vip_plan_classes
          where plan_id = v_plan.id
       )
     );

  select coalesce(jsonb_agg(dance_class_id), '[]'::jsonb)
    into v_class_ids
    from public.organization_vip_plan_classes
   where plan_id = v_plan.id;

  return jsonb_build_object(
    'success', true,
    'plan_id', v_plan.id,
    'organization_id', p_organization_id,
    'name', v_plan.name,
    'description', v_plan.description,
    'price', v_plan.price,
    'sessions_count', v_plan.sessions_count,
    'currency', v_plan.currency,
    'includes_all_classes', v_plan.includes_all_classes,
    'class_ids', v_class_ids,
    'class_count', v_count,
    'classes', v_classes
  );
end;
$fn$;

revoke all on function public.quote_vip_membership(uuid, uuid) from public, anon;
grant execute on function public.quote_vip_membership(uuid, uuid) to authenticated;

create or replace function private.purchase_vip_for_user(
  p_organization_id uuid,
  p_user_id         uuid
)
returns jsonb
language plpgsql
security definer
set search_path = pg_catalog, public, extensions
as $fn$
declare
  v_plan       record;
  v_vip_id     uuid;
  v_start      date := current_date;
  v_end        date := (current_date + interval '1 year')::date;
  v_class      record;
  v_enrollment uuid;
  v_pass_id    uuid;
  v_count      integer;
  v_total_sessions integer := 0;
  v_classes    jsonb := '[]'::jsonb;
begin
  select * into v_plan
    from public.organization_vip_plans
   where organization_id = p_organization_id
     and is_active
   for update;

  if not found then
    return jsonb_build_object('success', false, 'reason', 'La organización no ofrece pase VIP');
  end if;

  update public.vip_memberships vm
     set status = 'expired', updated_at = now()
   where vm.organization_id = p_organization_id
     and vm.user_id = p_user_id
     and vm.status = 'active'
     and vm.sessions_count > 0
     and (
       select count(*)
         from public.class_session_tickets cst
         join public.class_passes cp on cp.id = cst.class_pass_id
        where cp.vip_membership_id = vm.id
          and cst.status = 'used'
     ) >= vm.sessions_count;

  if exists (
    select 1 from public.vip_memberships
     where organization_id = p_organization_id
       and user_id = p_user_id
       and status = 'active'
       and ends_at >= current_date
  ) then
    return jsonb_build_object('success', false, 'reason', 'Ya tienes un pase VIP activo');
  end if;

  insert into public.vip_memberships
    (organization_id, user_id, plan_id, status, price, currency,
     starts_at, ends_at, sessions_count)
  values
    (p_organization_id, p_user_id, v_plan.id, 'active',
     v_plan.price, v_plan.currency, v_start, v_end, v_plan.sessions_count)
  returning id into v_vip_id;

  for v_class in
    select c.id, c.title, c.price, c.currency
      from public.dance_classes c
     where c.organization_id = p_organization_id
       and c.status = 'published'::public.class_status
       and (
         v_plan.includes_all_classes
         or c.id in (
           select dance_class_id
             from public.organization_vip_plan_classes
            where plan_id = v_plan.id
         )
       )
     order by c.title
  loop
    select ce.id into v_enrollment
      from public.class_enrollments ce
     where ce.dance_class_id = v_class.id
       and ce.user_id = p_user_id
       and ce.status in ('pending', 'approved', 'active')
     limit 1;

    if v_enrollment is null then
      insert into public.class_enrollments (dance_class_id, user_id, status)
      values (v_class.id, p_user_id, 'active')
      returning id into v_enrollment;
    end if;

    v_count := 0;

    insert into public.class_passes
      (enrollment_id, starts_at, ends_at, status, session_count, price,
       currency, total_amount, pass_type, vip_membership_id)
    values
      (v_enrollment, v_start, v_end, 'active', 0, 0,
       v_plan.currency, 0, 'vip', v_vip_id)
    returning id into v_pass_id;

    perform private.issue_class_ticket(
      v_pass_id, s.id, s.session_date, s.end_at
    )
      from public.dance_class_sessions s
     where s.dance_class_id = v_class.id
       and s.status = 'scheduled'::public.class_session_status
       and s.session_date between v_start and v_end
       and not exists (
         select 1
           from public.class_session_tickets cst
           join public.class_passes cp on cp.id = cst.class_pass_id
          where cp.enrollment_id = v_enrollment
            and cst.session_id = s.id
            and cst.status in ('issued', 'used')
       );

    select count(*) into v_count
      from public.class_session_tickets
     where class_pass_id = v_pass_id;

    update public.class_passes
       set session_count = v_count, updated_at = now()
     where id = v_pass_id;

    v_total_sessions := v_total_sessions + v_count;
    v_classes := v_classes || jsonb_build_object(
      'class_id', v_class.id,
      'title', v_class.title,
      'enrollment_id', v_enrollment,
      'pass_id', v_pass_id,
      'session_count', v_count
    );
  end loop;

  return jsonb_build_object(
    'success', true,
    'vip_membership_id', v_vip_id,
    'organization_id', p_organization_id,
    'plan_id', v_plan.id,
    'period_start', v_start,
    'period_end', v_end,
    'sessions_count', v_plan.sessions_count,
    'class_count', jsonb_array_length(v_classes),
    'session_count', v_total_sessions,
    'price', v_plan.price,
    'currency', v_plan.currency,
    'total_amount', v_plan.price,
    'classes', v_classes
  );
end;
$fn$;

revoke all on function private.purchase_vip_for_user(uuid, uuid)
  from public, anon, authenticated;
grant execute on function private.purchase_vip_for_user(uuid, uuid)
  to service_role;
