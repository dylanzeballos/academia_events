part of 'my_invitations_view.dart';

class _InvitationCardState extends ConsumerState<_InvitationCard> {
  _InvitationAction? _busy;
  String? _error;

  String get _organizationName =>
      widget.invitation.organizationName ?? 'Academia';

  String get _initial {
    final name = _organizationName.trim();
    return name.isEmpty ? '?' : name[0].toUpperCase();
  }

  Future<void> _accept() async {
    final ok = await showAppConfirm(
      context,
      title: 'Aceptar invitación',
      message: '¿Unirte a $_organizationName?',
      confirmLabel: 'Aceptar',
      icon: Icons.group_add_outlined,
    );
    if (!ok || !mounted) return;

    setState(() {
      _busy = _InvitationAction.accept;
      _error = null;
    });

    try {
      final result = await ref
          .read(organizationRepositoryProvider)
          .acceptInvitation(widget.invitation.id);
      if (!mounted) return;

      final error = result['error'];
      if (error != null) {
        setState(() {
          _busy = null;
          _error = friendlyError(error);
        });
        return;
      }

      ref.invalidate(myInvitationsProvider);
      ref.invalidate(myOrganizationsProvider);
      AppFeedback.success(context, 'Te uniste a $_organizationName.');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = null;
        _error = friendlyError(e);
      });
    }
  }

  Future<void> _decline() async {
    final ok = await showAppConfirm(
      context,
      title: 'Rechazar invitación',
      message: '¿Rechazar la invitación de $_organizationName?',
      confirmLabel: 'Rechazar',
      isDangerous: true,
    );
    if (!ok || !mounted) return;

    setState(() {
      _busy = _InvitationAction.decline;
      _error = null;
    });

    try {
      await ref
          .read(organizationRepositoryProvider)
          .declineInvitation(widget.invitation.id);
      if (!mounted) return;

      ref.invalidate(myInvitationsProvider);
      AppFeedback.info(context, 'Invitación rechazada.');
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _busy = null;
        _error = friendlyError(e);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final invitation = widget.invitation;
    final busy = _busy != null;
    final role = DisplayLabels.role(invitation.role);

    return Semantics(
      container: true,
      label: 'Invitación de $_organizationName como $role',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: context.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _OrganizationAvatar(
                  initial: _initial,
                  logoUrl: invitation.organizationLogoUrl,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _organizationName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.textOnBg,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                      if (invitation.inviterName != null) ...[
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            Icon(
                              Icons.person_outline_rounded,
                              size: 14,
                              color: context.textMuted,
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                'Invitado por ${invitation.inviterName}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: context.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _MetaChip(
                  icon: Icons.badge_outlined,
                  label: role,
                  color: AppColors.primary,
                ),
                if (invitation.expiresAt != null)
                  _MetaChip(
                    icon: Icons.schedule_rounded,
                    label: _expiryLabel(invitation.expiresAt!),
                    color: _expiryColor(invitation.expiresAt!),
                  ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.error.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                  border: Border.all(
                    color: AppColors.error.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      size: 16,
                      color: AppColors.error,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.error,
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: busy ? null : _decline,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.error,
                      side: BorderSide(
                        color: busy
                            ? context.divider
                            : AppColors.error.withValues(alpha: 0.7),
                      ),
                      minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusMedium,
                        ),
                      ),
                    ),
                    icon: _busy == _InvitationAction.decline
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.error,
                            ),
                          )
                        : const Icon(Icons.close_rounded, size: 18),
                    label: const Text('Rechazar'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: busy ? null : _accept,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusMedium,
                        ),
                      ),
                    ),
                    icon: _busy == _InvitationAction.accept
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Aceptar'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _expiryLabel(DateTime expiresAt) {
    final now = DateTime.now();
    final days = expiresAt.difference(now).inDays;

    if (expiresAt.isBefore(now)) return 'Venció';
    if (days == 0) return 'Vence hoy';
    if (days == 1) return 'Vence mañana';
    if (days < 7) return 'Vence en $days días';

    return 'Vence el ${DateFormat('d MMM', 'es').format(expiresAt)}';
  }

  Color _expiryColor(DateTime expiresAt) {
    final days = expiresAt.difference(DateTime.now()).inDays;
    if (expiresAt.isBefore(DateTime.now()) || days <= 2) {
      return AppColors.warning;
    }
    return context.textMuted;
  }
}
