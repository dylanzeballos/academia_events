part of 'event_filters_bar.dart';

class EventFiltersBar extends ConsumerWidget {
  const EventFiltersBar({
    super.key,
    this.showOrganizationFilter = true,
    this.dense = false,
  });

  final bool showOrganizationFilter;
  final bool dense;

  static const String _allDanceValue = '__all_dance__';
  static const String _allValue = '__all__';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(eventFiltersProvider);
    final danceAsync = ref.watch(publicDanceCategoriesProvider);
    final orgsAsync = ref.watch(organizationsWithEventsProvider);
    final departmentsAsync = ref.watch(publicDepartmentsProvider);

    final dance = danceAsync.value ?? const <DanceCategoryModel>[];
    final orgs = orgsAsync.value ?? const <OrganizationWithEventCount>[];
    final departments = departmentsAsync.value ?? const <DepartmentModel>[];
    final selectableOrgs = organizationsMatchingFilter(orgs, filter);

    // Si el estilo o la búsqueda excluyen a la academia elegida, se limpia la
    // selección para no dejar un filtro activo que ya no aparece en la lista.
    ref.listen(eventFiltersProvider, (previous, next) {
      final organizationId = next.organizationId;
      if (organizationId == null || orgs.isEmpty) return;
      final visible = organizationsMatchingFilter(orgs, next);
      if (!visible.any((organization) => organization.id == organizationId)) {
        ref.read(eventFiltersProvider.notifier).setOrganizationId(null);
      }
    });

    final selectedDanceNames = <String>[];
    if (filter.danceCategoryIds.isNotEmpty) {
      for (final c in dance) {
        if (filter.danceCategoryIds.contains(c.id)) {
          selectedDanceNames.add(c.name);
        }
      }
    }
    final danceLabel = filter.danceCategoryIds.isEmpty
        ? 'Estilo'
        : selectedDanceNames.isEmpty
        ? '${filter.danceCategoryIds.length} estilos'
        : selectedDanceNames.join(' · ');

    String? selectedOrgName;
    for (final o in orgs) {
      if (o.id == filter.organizationId) {
        selectedOrgName = o.name;
        break;
      }
    }
    final orgLabel = filter.organizationId != null && selectedOrgName != null
        ? selectedOrgName
        : 'Academia';

    DepartmentModel? selectedDepartment;
    for (final department in departments) {
      if (department.id == filter.departmentId) {
        selectedDepartment = department;
        break;
      }
    }
    final departmentLabel = selectedDepartment?.name ?? 'Ubicación';

    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        border: Border(bottom: BorderSide(color: context.divider, width: 1)),
      ),
      padding: EdgeInsets.symmetric(vertical: dense ? 6 : 8),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: dense ? 12 : 16),
        child: Row(
          children: [
            _PillMenu<String>(
              tooltip: 'Filtrar por ubicación',
              onSelected: (value) => ref
                  .read(eventFiltersProvider.notifier)
                  .setDepartmentId(value == _allValue ? null : value),
              itemBuilder: (context) => [
                _radioItem(
                  context,
                  _allValue,
                  filter.departmentId == null,
                  'Todas',
                ),
                for (final department in departments)
                  _radioItem(
                    context,
                    department.id,
                    department.id == filter.departmentId,
                    department.name,
                  ),
              ],
              child: _FilterPill(
                icon: Icons.location_on_outlined,
                label: departmentLabel,
                dense: dense,
                active: filter.departmentId != null,
              ),
            ),
            const SizedBox(width: 8),

            _PillMenu<String>(
              tooltip: 'Filtrar por estilo de baile',
              onSelected: (value) => ref
                  .read(eventFiltersProvider.notifier)
                  .setDanceCategoryIds(
                    value == _allDanceValue ? const [] : [value],
                  ),
              itemBuilder: (context) => [
                _radioItem(
                  context,
                  _allDanceValue,
                  filter.danceCategoryIds.isEmpty,
                  'Todos los estilos',
                ),
                for (final c in dance)
                  _radioItem(
                    context,
                    c.id,
                    filter.danceCategoryIds.contains(c.id),
                    c.name,
                  ),
              ],
              child: _FilterPill(
                icon: Icons.music_note_rounded,
                label: danceLabel,
                dense: dense,
                active: filter.danceCategoryIds.isNotEmpty,
              ),
            ),
            const SizedBox(width: 8),

            if (showOrganizationFilter) ...[
              _PillMenu<String>(
                tooltip: 'Filtrar por academia',
                enabled: selectableOrgs.isNotEmpty,
                onSelected: (value) => ref
                    .read(eventFiltersProvider.notifier)
                    .setOrganizationId(value == _allValue ? null : value),
                itemBuilder: (context) => [
                  _radioItem(
                    context,
                    _allValue,
                    selectedOrgName == null,
                    'Todas',
                  ),
                  for (final o in selectableOrgs)
                    _radioItem(
                      context,
                      o.id,
                      o.id == filter.organizationId,
                      o.name,
                    ),
                ],
                child: _FilterPill(
                  icon: Icons.apartment_rounded,
                  label: orgLabel,
                  dense: dense,
                  active: filter.organizationId != null,
                ),
              ),
              const SizedBox(width: 8),
            ],

            if (filter.hasActiveFilters) ...[
              const SizedBox(width: 6),
              TextButton.icon(
                onPressed: () =>
                    ref.read(eventFiltersProvider.notifier).reset(),
                icon: const Icon(Icons.close_rounded, size: 16),
                label: const Text('Limpiar'),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.error,
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  PopupMenuItem<T> _radioItem<T>(
    BuildContext context,
    T value,
    bool selected,
    String label,
  ) {
    return PopupMenuItem<T>(
      value: value,
      child: Row(
        children: [
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            size: 18,
            color: selected ? AppColors.primary : context.textMuted,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? AppColors.primary : context.textOnBg,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class EventFiltersButton extends ConsumerWidget {
  const EventFiltersButton({super.key, this.showOrganizationFilter = true});

  final bool showOrganizationFilter;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hasActiveFilters = ref.watch(eventFiltersProvider).hasActiveFilters;

    return Stack(
      clipBehavior: Clip.none,
      children: [
        IconButton(
          onPressed: () => showEventFiltersSheet(
            context,
            showOrganizationFilter: showOrganizationFilter,
          ),
          tooltip: 'Filtros',
          icon: Icon(
            hasActiveFilters
                ? Icons.filter_alt_rounded
                : Icons.filter_alt_outlined,
            color: context.textOnBg,
          ),
        ),
        if (hasActiveFilters)
          Positioned(
            right: 10,
            top: 10,
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(
                color: AppColors.primary,
                shape: BoxShape.circle,
              ),
            ),
          ),
      ],
    );
  }
}
