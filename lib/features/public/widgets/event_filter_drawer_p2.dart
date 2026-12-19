part of 'event_filter_drawer.dart';

class _LocationHierarchy extends ConsumerWidget {
  const _LocationHierarchy({
    required this.departmentsAsync,
    required this.provincesAsync,
    required this.municipalitiesAsync,
    required this.citiesAsync,
    required this.filter,
    required this.notifier,
  });

  final AsyncValue<List<DepartmentModel>> departmentsAsync;
  final AsyncValue<List<ProvinceModel>> provincesAsync;
  final AsyncValue<List<MunicipalityModel>> municipalitiesAsync;
  final AsyncValue<List<CityModel>> citiesAsync;
  final EventFilterState filter;
  final EventFiltersNotifier notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        departmentsAsync.when(
          loading: () => const _LoadingDropdown(),
          error: (_, _) => const SizedBox.shrink(),
          data: (departments) => _DropdownField<DepartmentModel>(
            label: 'Departamento',
            value: departments.firstWhere(
              (d) => d.id == filter.departmentId,
              orElse: () => DepartmentModel(id: '', name: '', code: ''),
            ),
            items: departments,
            onChanged: (dept) => notifier.setLocation(
              departmentId: dept?.id,
              provinceId: null,
              municipalityId: null,
              cityId: null,
            ),
            getLabel: (d) => d.name,
          ),
        ),
        if (filter.departmentId != null)
          provincesAsync.when(
            loading: () => const _LoadingDropdown(),
            error: (_, _) => const SizedBox.shrink(),
            data: (provinces) => _DropdownField<ProvinceModel>(
              label: 'Provincia',
              value: provinces.firstWhere(
                (p) => p.id == filter.provinceId,
                orElse: () => ProvinceModel(id: '', departmentId: '', name: ''),
              ),
              items: provinces,
              onChanged: (prov) => notifier.setLocation(
                departmentId: filter.departmentId,
                provinceId: prov?.id,
                municipalityId: null,
                cityId: null,
              ),
              getLabel: (p) => p.name,
            ),
          ),
        if (filter.provinceId != null)
          municipalitiesAsync.when(
            loading: () => const _LoadingDropdown(),
            error: (_, _) => const SizedBox.shrink(),
            data: (municipalities) => _DropdownField<MunicipalityModel>(
              label: 'Municipio',
              value: municipalities.firstWhere(
                (m) => m.id == filter.municipalityId,
                orElse: () =>
                    MunicipalityModel(id: '', provinceId: '', name: ''),
              ),
              items: municipalities,
              onChanged: (muni) => notifier.setLocation(
                departmentId: filter.departmentId,
                provinceId: filter.provinceId,
                municipalityId: muni?.id,
                cityId: null,
              ),
              getLabel: (m) => m.name,
            ),
          ),
        if (filter.municipalityId != null)
          citiesAsync.when(
            loading: () => const _LoadingDropdown(),
            error: (_, _) => const SizedBox.shrink(),
            data: (cities) => _DropdownField<CityModel>(
              label: 'Ciudad',
              value: cities.firstWhere(
                (c) => c.id == filter.cityId,
                orElse: () => CityModel(id: '', municipalityId: '', name: ''),
              ),
              items: cities,
              onChanged: (city) => notifier.setLocation(
                departmentId: filter.departmentId,
                provinceId: filter.provinceId,
                municipalityId: filter.municipalityId,
                cityId: city?.id,
              ),
              getLabel: (c) => c.name,
            ),
          ),
        if (filter.departmentId != null ||
            filter.provinceId != null ||
            filter.municipalityId != null ||
            filter.cityId != null)
          TextButton.icon(
            onPressed: () => notifier.clearLocation(),
            icon: const Icon(Icons.clear, size: 16),
            label: const Text('Limpiar ubicación'),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
          ),
      ],
    );
  }
}

class _DropdownField<T> extends StatelessWidget {
  const _DropdownField({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
    required this.getLabel,
  });

  final String label;
  final T value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final String Function(T) getLabel;

  bool _isEmpty(dynamic v) =>
      v == null || (v as dynamic).id?.toString().isEmpty == true;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: DropdownButtonFormField<T>(
        initialValue: _isEmpty(value) ? null : value,
        dropdownColor: context.cardBg,
        style: TextStyle(color: context.textOnBg),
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
        ),
        items: items.map((item) {
          return DropdownMenuItem<T>(
            value: item,
            child: Text(
              getLabel(item),
              style: TextStyle(color: context.textOnBg),
            ),
          );
        }).toList(),
        onChanged: onChanged,
        isExpanded: true,
      ),
    );
  }
}

class _LoadingDropdown extends StatelessWidget {
  const _LoadingDropdown();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Container(
        height: 56,
        decoration: BoxDecoration(
          color: context.divider.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        ),
      ),
    );
  }
}

class _DateRangeFilter extends ConsumerWidget {
  const _DateRangeFilter({required this.filter, required this.notifier});

  final EventFilterState filter;
  final EventFiltersNotifier notifier;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _DateField(
                label: 'Desde',
                date: filter.dateFrom,
                onTap: () => _pickDate(context, true),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _DateField(
                label: 'Hasta',
                date: filter.dateTo,
                onTap: () => _pickDate(context, false),
              ),
            ),
          ],
        ),
        if (filter.dateFrom != null || filter.dateTo != null)
          TextButton.icon(
            onPressed: () => notifier.clearDate(),
            icon: const Icon(Icons.clear, size: 16),
            label: const Text('Limpiar fechas'),
            style: TextButton.styleFrom(foregroundColor: AppColors.error),
          ),
      ],
    );
  }

  Future<void> _pickDate(BuildContext context, bool isFrom) async {
    final initialDate = isFrom
        ? filter.dateFrom ?? DateTime.now()
        : filter.dateTo ?? DateTime.now();
    final firstDate = isFrom
        ? DateTime.now().subtract(const Duration(days: 365))
        : (filter.dateFrom ?? DateTime.now());
    final lastDate = DateTime.now().add(const Duration(days: 365 * 2));

    final picked = await showDatePicker(
      context: context,
      initialDate: initialDate,
      firstDate: firstDate,
      lastDate: lastDate,
      locale: const Locale('es', 'BO'),
    );

    if (picked != null) {
      if (isFrom) {
        notifier.setDateRange(picked, filter.dateTo);
      } else {
        notifier.setDateRange(filter.dateFrom, picked);
      }
    }
  }
}
