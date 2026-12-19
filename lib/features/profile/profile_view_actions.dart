part of 'profile_view.dart';

extension _ProfileViewActions on _ProfileViewState {
  Widget _buildCreateOrgCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '¿Tienes una academia u organizas eventos?',
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Crea tu academia para administrar clases, eventos, '
            'instructores y entradas.',
            style: TextStyle(
              color: context.textMuted,
              fontSize: 12,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.add_business_outlined, size: 18),
              label: const Text('Crear mi academia'),
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
              ),
              onPressed: () => context.push(AppRoutes.organizationsCreate),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvitationsButton(BuildContext context, int pendingCount) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.mail_outline_rounded, color: AppColors.primary),
      title: Text(
        'Mis invitaciones',
        style: TextStyle(color: context.textOnBg, fontSize: 14),
      ),
      subtitle: Text(
        pendingCount > 0
            ? '$pendingCount pendiente${pendingCount == 1 ? '' : 's'}'
            : 'Invitaciones a academias',
        style: TextStyle(color: context.textMuted, fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (pendingCount > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                '$pendingCount',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, size: 20, color: context.textMuted),
        ],
      ),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const MyInvitationsView()),
      ),
    );
  }
}
