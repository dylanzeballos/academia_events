part of 'admin_dashboard_view.dart';

extension _AdminDashboardRecordCard on _AdminDashboardViewState {
  Widget _recordCard(Map<String, dynamic> row) {
    final title = _recordTitle(row);
    final detail = _recordDetail(row);
    final status = _readStatus(row);
    final hasStatus = status.isNotEmpty;
    final statusLabel = hasStatus ? _recordStatusLabel(status) : '';
    final hasActions = _hasActions(row);
    final semantics = [
      title,
      if (hasStatus) statusLabel,
      if (detail.isNotEmpty) detail,
    ].join('. ');

    return Semantics(
      container: true,
      label: semantics,
      child: Container(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(color: context.divider),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_section == AdminSection.organizations) ...[
                  _OrganizationLogo(
                    logoUrl: _text(row['logo_url']),
                    name: title,
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      color: context.textOnBg,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      height: 1.3,
                    ),
                  ),
                ),
                if (hasStatus) ...[
                  const SizedBox(width: 12),
                  AppStatusChip(
                    label: statusLabel,
                    color: _statusColor(context, status),
                  ),
                ],
              ],
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                detail,
                style: TextStyle(
                  color: context.textMuted,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ],
            if (hasActions) ...[
              const SizedBox(height: 10),
              Divider(height: 1, color: context.divider),
              const SizedBox(height: 10),
              if (_section == AdminSection.events) _eventActions(row),
              if (_section == AdminSection.categories) _categoryActions(row),
              if (_section == AdminSection.organizations)
                _organizationActions(row),
              if (_section == AdminSection.memberships &&
                  _isPendingMembership(status))
                _membershipActions(row),
              if (_section == AdminSection.payouts &&
                  (status == 'pending' || status == 'processing'))
                _payoutStatusActions(row),
              if (_section == AdminSection.organizations) _payoutButton(row),
            ],
          ],
        ),
      ),
    );
  }

  bool _isPendingMembership(String status) =>
      status == 'pending' || status == 'past_due';

  String _recordStatusLabel(String status) {
    if (_section == AdminSection.users) {
      if (status == 'active') return 'Activo';
      if (status == 'inactive') return 'Inactivo';
    }
    return DisplayLabels.status(status, fallback: 'Sin estado');
  }

  bool _hasActions(Map<String, dynamic> row) {
    final status = _readStatus(row);
    return switch (_section) {
      AdminSection.events => _eventHasActions(row),
      AdminSection.organizations => true,
      AdminSection.categories => true,
      AdminSection.memberships => _isPendingMembership(status),
      AdminSection.payouts => status == 'pending' || status == 'processing',
      _ => false,
    };
  }

  bool _eventHasActions(Map<String, dynamic> row) {
    final status = _readStatus(row);
    return status == 'approved' || status == 'suspended';
  }
}
