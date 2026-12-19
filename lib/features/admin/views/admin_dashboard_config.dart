part of 'admin_dashboard_view.dart';

class _AdminNavGroup {
  const _AdminNavGroup(this.label, this.sections);

  final String label;
  final List<AdminSection> sections;
}

const _navGroups = <_AdminNavGroup>[
  _AdminNavGroup('General', [AdminSection.dashboard]),
  _AdminNavGroup('Comunidad', [AdminSection.users, AdminSection.organizations]),
  _AdminNavGroup('Contenido', [
    AdminSection.events,
    AdminSection.classes,
    AdminSection.categories,
  ]),
  _AdminNavGroup('Membresías y pagos', [
    AdminSection.memberships,
    AdminSection.payments,
    AdminSection.publicationPayments,
    AdminSection.sales,
    AdminSection.payouts,
  ]),
  _AdminNavGroup('Plataforma', [AdminSection.pagosya, AdminSection.audit]),
];

class _AdminShortcut {
  const _AdminShortcut(this.section, this.icon, this.description);

  final AdminSection section;
  final IconData icon;
  final String description;
}

const _shortcuts = <_AdminShortcut>[
  _AdminShortcut(
    AdminSection.organizations,
    Icons.apartment_outlined,
    'Estado, cobros y liquidaciones de cada academia.',
  ),
  _AdminShortcut(
    AdminSection.memberships,
    Icons.card_membership_outlined,
    'Solicitudes pendientes y suscripciones activas.',
  ),
  _AdminShortcut(
    AdminSection.payments,
    Icons.payments_outlined,
    'Pagos de membresías, entradas y publicaciones.',
  ),
  _AdminShortcut(
    AdminSection.pagosya,
    Icons.account_balance_wallet_outlined,
    'Integración de cobros, planes y webhooks.',
  ),
];
