part of 'admin_dashboard_view.dart';

extension _AdminDashboardSectionMeta on _AdminDashboardViewState {
  IconData _iconFor(AdminSection section) => switch (section) {
    AdminSection.dashboard => Icons.dashboard_outlined,
    AdminSection.users => Icons.people_outline,
    AdminSection.organizations => Icons.apartment_outlined,
    AdminSection.events => Icons.event_outlined,
    AdminSection.categories => Icons.category_outlined,
    AdminSection.classes => Icons.school_outlined,
    AdminSection.memberships => Icons.card_membership_outlined,
    AdminSection.pagosya => Icons.account_balance_wallet_outlined,
    AdminSection.payments ||
    AdminSection.publicationPayments => Icons.payments_outlined,
    AdminSection.sales => Icons.shopping_bag_outlined,
    AdminSection.payouts => Icons.account_balance_outlined,
    AdminSection.audit => Icons.history,
  };
}

String _sectionDescription(AdminSection section) => switch (section) {
  AdminSection.dashboard =>
    'Revisa la actividad de la plataforma y accede a cada área.',
  AdminSection.users => 'Cuentas registradas en la plataforma y sus roles.',
  AdminSection.organizations =>
    'Academias: estado, cuenta de cobros y liquidaciones.',
  AdminSection.events =>
    'Modera eventos, aprueba publicaciones y genera el QR cuando corresponda.',
  AdminSection.categories =>
    'Categorías disponibles para clasificar eventos y clases.',
  AdminSection.classes =>
    'Clases creadas por las academias y su estado de publicación.',
  AdminSection.memberships =>
    'Solicitudes de membresía pendientes de verificación y suscripciones.',
  AdminSection.payments => 'Pagos registrados en la plataforma.',
  AdminSection.pagosya =>
    'Integración de cobros, planes de membresía y webhooks.',
  AdminSection.publicationPayments => 'Pagos de publicación de eventos.',
  AdminSection.sales => 'Órdenes y ventas de entradas, clases y pases.',
  AdminSection.payouts => 'Liquidaciones a academias.',
  AdminSection.audit => 'Registro de acciones administrativas.',
};

String _readStatus(Map<String, dynamic> row) {
  final moderationStatus = row['moderation_status'];
  if (moderationStatus != null) return moderationStatus.toString();
  final status = row['status'];
  if (status != null) return status.toString();
  final isActive = row['is_active'];
  if (isActive is bool) return isActive ? 'active' : 'inactive';
  return '';
}

Color _statusColor(BuildContext context, String status) {
  return switch (status) {
    'approved' ||
    'active' ||
    'paid' ||
    'completed' ||
    'accepted' ||
    'published' ||
    'issued' ||
    'used' ||
    'present' => AppColors.success,
    'rejected' ||
    'failed' ||
    'suspended' ||
    'absent' ||
    'declined' => AppColors.error,
    'pending' ||
    'pending_approval' ||
    'processing' ||
    'past_due' ||
    'late' ||
    'scheduled' ||
    'draft' ||
    'open' ||
    'inactive' ||
    'expired' ||
    'cancelled' ||
    'canceled' => AppColors.warning,
    _ => context.textMuted,
  };
}
