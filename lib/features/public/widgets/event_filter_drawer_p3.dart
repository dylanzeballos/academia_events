part of 'event_filter_drawer.dart';

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.date,
    required this.onTap,
  });

  final String label;
  final DateTime? date;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          labelStyle: TextStyle(color: context.textMuted),
          filled: true,
          fillColor: context.cardBg,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            borderSide: BorderSide(color: context.divider),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            borderSide: BorderSide(color: context.divider),
          ),
          suffixIcon: Icon(
            Icons.calendar_today_outlined,
            size: 18,
            color: context.textMuted,
          ),
        ),
        child: Text(
          date != null
              ? '${date!.day}/${date!.month}/${date!.year}'
              : 'Seleccionar',
          style: TextStyle(
            color: date != null ? context.textOnBg : context.textMuted,
          ),
        ),
      ),
    );
  }
}

class _PriceRangeFilter extends ConsumerWidget {
  const _PriceRangeFilter({required this.filter, required this.notifier});

  final EventFilterState filter;
  final EventFiltersNotifier notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                keyboardType: TextInputType.number,
                style: TextStyle(color: context.textOnBg),
                decoration: InputDecoration(
                  labelText: 'Mín',
                  labelStyle: TextStyle(color: context.textMuted),
                  filled: true,
                  fillColor: context.cardBg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                    borderSide: BorderSide(color: context.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                    borderSide: BorderSide(color: context.divider),
                  ),
                  prefixText: 'Bs ',
                ),
                onChanged: (value) {
                  final parsed = double.tryParse(value);
                  if (parsed != null) {
                    notifier.setPriceRange(parsed, filter.priceMax);
                  }
                },
                controller: TextEditingController(
                  text: filter.priceMin?.toStringAsFixed(0) ?? '',
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                keyboardType: TextInputType.number,
                style: TextStyle(color: context.textOnBg),
                decoration: InputDecoration(
                  labelText: 'Máx',
                  labelStyle: TextStyle(color: context.textMuted),
                  filled: true,
                  fillColor: context.cardBg,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                    borderSide: BorderSide(color: context.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                    borderSide: BorderSide(color: context.divider),
                  ),
                  prefixText: 'Bs ',
                ),
                onChanged: (value) {
                  final parsed = double.tryParse(value);
                  if (parsed != null) {
                    notifier.setPriceRange(filter.priceMin, parsed);
                  }
                },
                controller: TextEditingController(
                  text: filter.priceMax?.toStringAsFixed(0) ?? '',
                ),
              ),
            ),
          ],
        ),
        if (filter.priceMin != null || filter.priceMax != null)
          TextButton.icon(
            onPressed: () => notifier.clearPrice(),
            icon: const Icon(Icons.clear, size: 16),
            label: const Text('Limpiar precio'),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
          ),
      ],
    );
  }
}

class _SortFilter extends ConsumerWidget {
  const _SortFilter({required this.filter, required this.notifier});

  final EventFilterState filter;
  final EventFiltersNotifier notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DropdownButtonFormField<EventSortBy>(
      initialValue: filter.sortBy,
      dropdownColor: context.cardBg,
      style: TextStyle(color: context.textOnBg),
      decoration: InputDecoration(
        filled: true,
        fillColor: context.cardBg,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          borderSide: BorderSide(color: context.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
          borderSide: BorderSide(color: context.divider),
        ),
      ),
      items: EventSortBy.values.map((sort) {
        return DropdownMenuItem<EventSortBy>(
          value: sort,
          child: Text(
            _sortLabel(sort),
            style: TextStyle(color: context.textOnBg),
          ),
        );
      }).toList(),
      onChanged: (value) {
        if (value != null) notifier.setSortBy(value);
      },
      isExpanded: true,
    );
  }

  String _sortLabel(EventSortBy sort) {
    switch (sort) {
      case EventSortBy.dateAsc:
        return 'Fecha: más próximos';
      case EventSortBy.dateDesc:
        return 'Fecha: más lejanos';
      case EventSortBy.priceAsc:
        return 'Precio: menor a mayor';
      case EventSortBy.priceDesc:
        return 'Precio: mayor a menor';
      case EventSortBy.relevance:
        return 'Relevancia';
    }
  }
}
