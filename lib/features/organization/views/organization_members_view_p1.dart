part of 'organization_members_view.dart';

class OrganizationMembersView extends ConsumerWidget {
  const OrganizationMembersView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final membersAsync = ref.watch(organizationMembersProvider);
    final myRole = ref.watch(myOrgRoleProvider);
    final canManage = myRole?.canManageMembers ?? false;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: membersAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: AppBanner(message: friendlyError(e)),
          ),
        ),
        data: (members) {
          if (members.isEmpty) {
            return AppEmptyState(
              icon: Icons.people_outline,
              title: 'Sin miembros',
              message: 'Invita a tu equipo para empezar a colaborar.',
              actionLabel: canManage ? 'Invitar miembro' : null,
              onAction: canManage
                  ? () => _showInviteDialog(context, ref)
                  : null,
            );
          }

          final groups = <MemberRole, List<OrganizationMemberWithProfile>>{};
          for (final member in members) {
            groups.putIfAbsent(member.member.role, () => []).add(member);
          }

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              ref.invalidate(organizationMembersProvider);
            },
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        members.length == 1
                            ? '1 miembro en el equipo'
                            : '${members.length} miembros en el equipo',
                        style: TextStyle(
                          color: context.textOnBg,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (canManage)
                      TextButton.icon(
                        onPressed: () => _showInviteDialog(context, ref),
                        icon: const Icon(Icons.person_add_alt_1, size: 18),
                        label: const Text('Invitar'),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                for (final role in MemberRole.values)
                  if (groups.containsKey(role)) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 12, 4, 6),
                      child: Text(
                        '${role.displayName} · ${groups[role]!.length}',
                        style: TextStyle(
                          color: context.textMuted,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    for (final m in groups[role]!)
                      _MemberTile(
                        member: m,
                        isAdmin: canManage,
                        isOwner: m.member.role.isOwner,
                        canChangeRoles: myRole?.canChangeRoles ?? false,
                        onRoleChanged: canManage && !m.member.role.isOwner
                            ? (newRole) async {
                                final repo = ref.read(
                                  organizationRepositoryProvider,
                                );
                                await repo.updateMemberRole(
                                  memberId: m.member.id,
                                  newRole: newRole,
                                );
                                ref.invalidate(organizationMembersProvider);
                              }
                            : null,
                        onRemove: canManage && !m.member.role.isOwner
                            ? () => _confirmRemove(context, ref, m)
                            : null,
                      ),
                  ],
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _confirmRemove(
    BuildContext context,
    WidgetRef ref,
    OrganizationMemberWithProfile member,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: context.cardBg,
        title: Text(
          'Eliminar miembro',
          style: TextStyle(color: context.textOnBg),
        ),
        content: Text(
          '¿Eliminar a ${member.profileName} del equipo? Perderá el acceso a la '
          'academia.',
          style: TextStyle(color: context.textMuted, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancelar', style: TextStyle(color: context.textMuted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      await ref
          .read(organizationRepositoryProvider)
          .removeMember(member.member.id);
      ref.invalidate(organizationMembersProvider);
      if (context.mounted) {
        AppFeedback.success(context, '${member.profileName} salió del equipo.');
      }
    } catch (e) {
      if (context.mounted) AppFeedback.error(context, friendlyError(e));
    }
  }

  void _showInviteDialog(BuildContext context, WidgetRef ref) {
    final emailCtrl = TextEditingController();
    String selectedRole = 'check_in_staff';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: context.cardBg,
          title: Text(
            'Invitar miembro',
            style: TextStyle(
              color: context.textOnBg,
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: emailCtrl,
                keyboardType: TextInputType.emailAddress,
                style: TextStyle(color: context.textOnBg),
                decoration: InputDecoration(
                  labelText: 'Correo del invitado',
                  labelStyle: TextStyle(color: context.textMuted),
                  hintText: 'correo@ejemplo.com',
                  prefixIcon: const Icon(Icons.email_outlined),
                ),
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selectedRole,
                dropdownColor: context.cardBg,
                style: TextStyle(color: context.textOnBg),
                decoration: InputDecoration(
                  labelText: 'Rol',
                  labelStyle: TextStyle(color: context.textMuted),
                  prefixIcon: const Icon(Icons.work_outline),
                ),
                items: MemberRole.values
                    .where((r) => !r.isOwner)
                    .map(
                      (r) => DropdownMenuItem(
                        value: r.value,
                        child: Text(
                          r.displayName,
                          style: TextStyle(color: context.textOnBg),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setDialogState(() => selectedRole = v);
                },
              ),
              const SizedBox(height: 8),
              Text(
                'El usuario recibirá la invitación en la plataforma y podrá aceptar o rechazar.',
                style: TextStyle(color: context.textMuted, fontSize: 12),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(
                'Cancelar',
                style: TextStyle(color: context.textMuted),
              ),
            ),
            TextButton(
              onPressed: () async {
                final email = emailCtrl.text.trim();
                if (email.isEmpty || !email.contains('@')) {
                  AppFeedback.warning(ctx, 'Ingresa un correo válido.');
                  return;
                }

                final orgId = ref.read(selectedOrganizationIdProvider);
                if (orgId == null) return;

                final repo = ref.read(organizationRepositoryProvider);
                try {
                  await repo.sendInvitation(
                    orgId: orgId,
                    email: email,
                    role: selectedRole,
                  );
                  ref.invalidate(orgInvitationsProvider);
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (context.mounted) {
                    AppFeedback.success(
                      context,
                      'Invitación enviada a $email.',
                    );
                  }
                } catch (e) {
                  if (ctx.mounted) {
                    AppFeedback.error(ctx, friendlyError(e));
                  }
                }
              },
              child: const Text(
                'Enviar invitación',
                style: TextStyle(
                  color: AppColors.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
