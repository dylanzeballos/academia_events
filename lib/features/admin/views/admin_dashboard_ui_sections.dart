part of 'admin_dashboard_view.dart';

extension _AdminDashboardUiSections on _AdminDashboardViewState {
  Widget _sectionHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 22, 24, 12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 520;
          final action = _section == AdminSection.categories
              ? FilledButton.icon(
                  style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
                  onPressed: _openCategoryForm,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Nueva categoría'),
                )
              : null;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      _section.label,
                      style: TextStyle(
                        color: context.textOnBg,
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                      ),
                    ),
                  ),
                  if (!compact && action != null) ...[
                    const SizedBox(width: 12),
                    action,
                  ],
                ],
              ),
              const SizedBox(height: 4),
              Text(
                _sectionDescription(_section),
                style: TextStyle(
                  color: context.textMuted,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
              if (compact && action != null) ...[
                const SizedBox(height: 12),
                Align(alignment: Alignment.centerLeft, child: action),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _paginationFooter({
    required int page,
    required int totalPages,
    required int start,
    required int end,
    required int total,
  }) {
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        children: [
          Semantics(
            liveRegion: true,
            label: 'Mostrando registros ${start + 1} a $end de $total',
            child: Text(
              'Mostrando ${start + 1}–$end de $total',
              style: TextStyle(color: context.textMuted, fontSize: 12),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: page > 0 ? () => _changePage(page - 1) : null,
                icon: const Icon(Icons.chevron_left_rounded, size: 18),
                label: const Text('Anterior'),
              ),
              Text(
                'Página ${page + 1} de $totalPages',
                style: TextStyle(
                  color: context.textOnBg,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: page < totalPages - 1
                    ? () => _changePage(page + 1)
                    : null,
                icon: const Icon(Icons.chevron_right_rounded, size: 18),
                label: const Text('Siguiente'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
