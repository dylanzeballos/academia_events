-- Migración recuperada desde la base remota (drift): ya estaba aplicada como
-- versión 20261126022139 pero faltaba el archivo en el repositorio.
-- Se recrea tal cual para que `supabase db push` no la vuelva a ejecutar ni
-- quede como diferencia entre entornos.

drop policy if exists invitations_select_org_admin on public.organization_invitations;
create policy invitations_select_org_admin on public.organization_invitations
  for select to authenticated
  using (
    exists (
      select 1
        from public.organization_members m
       where m.organization_id = organization_invitations.organization_id
         and m.user_id = auth.uid()
         and m.is_active
         and m.role in ('owner', 'admin')
    )
    or private.is_platform_admin()
  );

drop policy if exists invitations_insert_org_admin on public.organization_invitations;
create policy invitations_insert_org_admin on public.organization_invitations
  for insert to authenticated
  with check (
    invited_by = auth.uid()
    and (
      exists (
        select 1
          from public.organization_members m
         where m.organization_id = organization_invitations.organization_id
           and m.user_id = auth.uid()
           and m.is_active
           and m.role in ('owner', 'admin')
      )
      or private.is_platform_admin()
    )
  );

drop policy if exists invitations_delete_org_admin on public.organization_invitations;
create policy invitations_delete_org_admin on public.organization_invitations
  for delete to authenticated
  using (
    exists (
      select 1
        from public.organization_members m
       where m.organization_id = organization_invitations.organization_id
         and m.user_id = auth.uid()
         and m.is_active
         and m.role in ('owner', 'admin')
    )
    or private.is_platform_admin()
  );

notify pgrst, 'reload schema';
