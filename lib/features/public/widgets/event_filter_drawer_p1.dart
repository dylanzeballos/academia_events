part of 'event_filter_drawer.dart';

class EventFilterDrawer extends ConsumerWidget {
  const EventFilterDrawer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(eventFiltersProvider);
    final notifier = ref.read(eventFiltersProvider.notifier);
    final categoriesAsync = ref.watch(publicEventCategoriesProvider);
    final danceCategoriesAsync = ref.watch(publicDanceCategoriesProvider);
    final departmentsAsync = ref.watch(publicDepartmentsProvider);
    final provincesAsync = ref.watch(publicProvincesProvider);
    final municipalitiesAsync = ref.watch(publicMunicipalitiesProvider);
    final citiesAsync = ref.watch(publicCitiesProvider);

    return Drawer(
      backgroundColor: context.cardBg,
      width: MediaQuery.of(context).size.width * 0.85,
      child: SafeArea(
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(bottom: BorderSide(color: context.divider)),
              ),
              child: Row(
                children: [
                  Text(
                    'Filtros',
                    style: TextStyle(
                      color: context.textOnBg,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  if (filter.hasActiveFilters)
                    TextButton.icon(
                      onPressed: () => notifier.reset(),
                      icon: const Icon(Icons.clear_all, size: 18),
                      label: const Text('Limpiar todo'),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.error,
                      ),
                    ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: Icon(Icons.close, color: context.textOnBg),
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSection(
                      context,
                      title: 'Categoría',
                      child: categoriesAsync.when(
                        loading: () => const _LoadingChips(),
                        error: (_, _) => const SizedBox.shrink(),
                        data: (categories) => Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: categories.map((cat) {
                            final selected = filter.categoryIds.contains(
                              cat.id,
                            );
                            return FilterChip(
                              label: Text(cat.name),
                              selected: selected,
                              onSelected: (_) =>
                                  notifier.toggleCategory(cat.id),
                              selectedColor: AppColors.primary.withValues(
                                alpha: 0.2,
                              ),
                              checkmarkColor: AppColors.primary,
                              labelStyle: TextStyle(
                                color: selected
                                    ? AppColors.primary
                                    : context.textOnBg,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    _buildSection(
                      context,
                      title: 'Categoría de baile',
                      child: danceCategoriesAsync.when(
                        loading: () => const _LoadingChips(),
                        error: (_, _) => const SizedBox.shrink(),
                        data: (categories) => Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: categories.map((cat) {
                            final selected = filter.danceCategoryIds.contains(
                              cat.id,
                            );
                            return FilterChip(
                              label: Text(cat.name),
                              selected: selected,
                              onSelected: (_) => notifier.setDanceCategoryIds(
                                selected ? const [] : [cat.id],
                              ),
                              selectedColor: AppColors.secondary.withValues(
                                alpha: 0.2,
                              ),
                              checkmarkColor: AppColors.secondary,
                              labelStyle: TextStyle(
                                color: selected
                                    ? AppColors.secondary
                                    : context.textOnBg,
                                fontWeight: selected
                                    ? FontWeight.w600
                                    : FontWeight.normal,
                              ),
                            );
                          }).toList(),
                        ),
                      ),
                    ),
                    _buildSection(
                      context,
                      title: 'Ubicación',
                      child: _LocationHierarchy(
                        departmentsAsync: departmentsAsync,
                        provincesAsync: provincesAsync,
                        municipalitiesAsync: municipalitiesAsync,
                        citiesAsync: citiesAsync,
                        filter: filter,
                        notifier: notifier,
                      ),
                    ),
                    _buildSection(
                      context,
                      title: 'Fecha',
                      child: _DateRangeFilter(
                        filter: filter,
                        notifier: notifier,
                      ),
                    ),
                    _buildSection(
                      context,
                      title: 'Precio',
                      child: _PriceRangeFilter(
                        filter: filter,
                        notifier: notifier,
                      ),
                    ),
                    _buildSection(
                      context,
                      title: 'Ordenar por',
                      child: _SortFilter(filter: filter, notifier: notifier),
                    ),
                  ],
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: context.divider)),
              ),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.pop(context),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSizes.radiusMedium,
                      ),
                    ),
                  ),
                  child: const Text(
                    'Aplicar filtros',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _LoadingChips extends StatelessWidget {
  const _LoadingChips();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: List.generate(
        3,
        (index) => Container(
          height: 32,
          width: 80,
          decoration: BoxDecoration(
            color: context.divider.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}
