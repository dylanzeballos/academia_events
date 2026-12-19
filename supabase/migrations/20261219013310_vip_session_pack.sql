-- ============================================================================
-- Pase VIP por número de sesiones y precio único
-- Fecha: 2026-12-19
-- ============================================================================
-- - organization_vip_plans: price_monthly -> price, + sessions_count.
-- - vip_memberships: + sessions_count (cupo comprado).
-- - El cupo se descuenta al usar tickets (QR o asistencia manual).
-- ============================================================================

do $$
begin
  if exists (
    select 1 from information_schema.columns
     where table_schema = 'public'
       and table_name = 'organization_vip_plans'
       and column_name = 'price_monthly'
  ) and not exists (
    select 1 from information_schema.columns
     where table_schema = 'public'
       and table_name = 'organization_vip_plans'
       and column_name = 'price'
  ) then
    alter table public.organization_vip_plans rename column price_monthly to price;
  end if;
end $$;

alter table public.organization_vip_plans
  add column if not exists sessions_count integer not null default 20;

alter table public.organization_vip_plans
  drop constraint if exists organization_vip_plans_sessions_count_check;
alter table public.organization_vip_plans
  add constraint organization_vip_plans_sessions_count_check
  check (sessions_count > 0);

comment on column public.organization_vip_plans.price is
  'Precio único del Pase VIP (no mensual).';
comment on column public.organization_vip_plans.sessions_count is
  'Cantidad de sesiones incluidas en el Pase VIP.';

alter table public.vip_memberships
  add column if not exists sessions_count integer not null default 0;

update public.vip_memberships vm
   set sessions_count = coalesce(p.sessions_count, 20)
  from public.organization_vip_plans p
 where p.id = vm.plan_id
   and vm.sessions_count = 0;

update public.vip_memberships
   set sessions_count = 20
 where sessions_count = 0;

alter table public.vip_memberships
  drop constraint if exists vip_memberships_sessions_count_check;
alter table public.vip_memberships
  add constraint vip_memberships_sessions_count_check
  check (sessions_count >= 0);

create or replace function private.guard_vip_ticket_quota()
returns trigger
language plpgsql
security definer
set search_path = pg_catalog, public
as $$
declare
  v_membership_id uuid;
  v_total integer;
  v_used integer;
begin
  if new.status = 'used' and old.status is distinct from 'used' then
    select cp.vip_membership_id into v_membership_id
      from public.class_passes cp
     where cp.id = new.class_pass_id;

    if v_membership_id is not null then
      select vm.sessions_count into v_total
        from public.vip_memberships vm
       where vm.id = v_membership_id;

      select count(*) into v_used
        from public.class_session_tickets cst
        join public.class_passes cp on cp.id = cst.class_pass_id
       where cp.vip_membership_id = v_membership_id
         and cst.status = 'used'
         and cst.id <> new.id;

      if coalesce(v_total, 0) > 0 and v_used >= v_total then
        raise exception 'No te quedan sesiones de tu Pase VIP'
          using errcode = 'P0001';
      end if;
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists guard_vip_ticket_quota on public.class_session_tickets;
create trigger guard_vip_ticket_quota
  before update of status on public.class_session_tickets
  for each row execute function private.guard_vip_ticket_quota();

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
  v_plan     record;
  v_classes  jsonb;
  v_cats     jsonb;
  v_count    integer;
  v_uid      uuid := coalesce(p_user_id, auth.uid());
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
       or c.dance_category_id in (
         select dance_category_id
           from public.organization_vip_plan_categories
          where plan_id = v_plan.id
       )
     );

  select coalesce(jsonb_agg(dance_category_id), '[]'::jsonb)
    into v_cats
    from public.organization_vip_plan_categories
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
    'category_ids', v_cats,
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
         or c.dance_category_id in (
           select dance_category_id
             from public.organization_vip_plan_categories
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

create or replace function public.fetch_my_vip_memberships()
returns jsonb
language plpgsql
security definer
set search_path = public
as $fn$
declare
  v_result jsonb;
begin
  select coalesce(jsonb_agg(row_to_json(t)::jsonb), '[]'::jsonb)
    into v_result
    from (
      select vm.id,
             vm.organization_id,
             o.name as organization_name,
             vm.status,
             vm.price,
             vm.currency,
             vm.starts_at,
             vm.ends_at,
             p.name as plan_name,
             vm.sessions_count as classes_total,
             coalesce((
               select count(*)
                 from public.class_session_tickets cst
                 join public.class_passes cp on cp.id = cst.class_pass_id
                where cp.vip_membership_id = vm.id
                  and cst.status = 'used'
             ), 0)::int as classes_used,
             greatest(
               vm.sessions_count - coalesce((
                 select count(*)
                   from public.class_session_tickets cst
                   join public.class_passes cp on cp.id = cst.class_pass_id
                  where cp.vip_membership_id = vm.id
                    and cst.status = 'used'
               ), 0),
               0
             )::int as classes_remaining
        from public.vip_memberships vm
        join public.organizations o on o.id = vm.organization_id
        left join public.organization_vip_plans p on p.id = vm.plan_id
       where vm.user_id = auth.uid()
       order by vm.created_at desc
    ) t;

  return v_result;
end;
$fn$;

grant execute on function public.fetch_my_vip_memberships() to authenticated;
