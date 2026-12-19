part of 'admin_dashboard_view.dart';

extension _AdminDashboardNavigation on _AdminDashboardViewState {
  Widget _navigation(int dueCommissions) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(12, 16, 12, 24),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                ),
                child: const Icon(
                  Icons.admin_panel_settings_outlined,
                  color: AppColors.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Panel central',
                      style: TextStyle(
                        color: context.textOnBg,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    Text(
                      'Administración de plataforma',
                      style: TextStyle(
                        color: context.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        for (final group in _navGroups) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 18, 12, 6),
            child: Text(
              group.label,
              style: TextStyle(
                color: context.textMuted,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          for (final section in group.sections)
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: ListTile(
                dense: true,
                selected: _section == section,
                selectedTileColor: AppColors.primary.withValues(alpha: 0.10),
                selectedColor: AppColors.primary,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                minLeadingWidth: 22,
                leading: section == AdminSection.pagosya && dueCommissions > 0
                    ? Badge.count(
                        count: dueCommissions,
                        backgroundColor: AppColors.warning,
                        textColor: AppColors.lightText,
                        child: Icon(_iconFor(section), size: 20),
                      )
                    : Icon(_iconFor(section), size: 20),
                title: Text(
                  section.label,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                trailing: section == AdminSection.pagosya && dueCommissions > 0
                    ? Text(
                        '$dueCommissions',
                        style: const TextStyle(
                          color: AppColors.warning,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : _section == section
                    ? const Icon(Icons.chevron_right_rounded, size: 18)
                    : null,
                onTap: () => _select(section),
              ),
            ),
        ],
      ],
    );
  }
}
