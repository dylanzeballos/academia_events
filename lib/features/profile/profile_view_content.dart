part of 'profile_view.dart';

extension _ProfileViewContent on _ProfileViewState {
  Widget _buildContent(ProfileModel profile) {
    final avatarUrl = ref.watch(resolvedAvatarUrlProvider);
    final email = ref.read(authRepositoryProvider).currentUser?.email;
    final isAcademy =
        ref.watch(effectiveLayoutModeProvider) == AppLayoutMode.academy;
    final hasOrgs =
        (ref.watch(myOrganizationsProvider).value ?? const []).isNotEmpty;
    final pendingInvitations =
        ref.watch(myInvitationsProvider).value?.length ?? 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        _ProfileHeader(
          profile: profile,
          avatarUrl: avatarUrl,
          isAcademy: isAcademy,
          onEdit: () => _openEditSheet(profile),
          onPickAvatar: () => _pickAvatar(profile),
        ),
        const SizedBox(height: 16),
        AppSectionCard(
          title: 'Cuenta',
          icon: Icons.badge_outlined,
          trailing: TextButton(
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primary,
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 8),
            ),
            onPressed: () => _openEditSheet(profile),
            child: const Text('Editar', style: TextStyle(fontSize: 12)),
          ),
          children: [
            _FieldRow(label: 'Nombre', value: profile.fullName),
            _FieldRow(
              label: 'Teléfono',
              value: profile.phoneNumber?.trim().isNotEmpty == true
                  ? profile.phoneNumber!
                  : 'Sin teléfono',
            ),
            _FieldRow(
              label: 'Correo electrónico',
              value: email ?? 'Sin correo',
            ),
          ],
        ),
        const SizedBox(height: 12),
        AppSectionCard(
          title: 'Preferencias',
          icon: Icons.tune_rounded,
          children: [
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.palette_outlined, color: AppColors.primary),
              title: Text(
                'Tema',
                style: TextStyle(color: context.textOnBg, fontSize: 14),
              ),
              subtitle: Text(
                themeModeLabel(ref.watch(themeModeProvider)),
                style: TextStyle(color: context.textMuted, fontSize: 12),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Cambiar',
                    style: TextStyle(
                      color: AppColors.primary,
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 2),
                  Icon(
                    Icons.chevron_right_rounded,
                    size: 20,
                    color: context.textMuted,
                  ),
                ],
              ),
              onTap: () => _openThemeSheet(context, ref),
            ),
            if (hasOrgs) ...[
              Divider(height: 20, color: context.divider),
              _buildModeTile(context, ref, isAcademy),
            ],
          ],
        ),
        const SizedBox(height: 12),
        AppSectionCard(
          title: 'Academia',
          icon: Icons.storefront_outlined,
          children: [
            if (!hasOrgs) ...[
              _buildCreateOrgCard(context),
              const SizedBox(height: 12),
            ],
            _buildInvitationsButton(context, pendingInvitations),
          ],
        ),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: _signOut,
          icon: const Icon(Icons.logout_rounded, size: 18),
          label: const Text('Cerrar sesión'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.error,
            side: BorderSide(color: AppColors.error.withValues(alpha: 0.5)),
            minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          ),
        ),
      ],
    );
  }
}
