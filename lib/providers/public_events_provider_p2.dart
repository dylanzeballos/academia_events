part of 'public_events_provider.dart';

final publicMunicipalitiesProvider = FutureProvider<List<MunicipalityModel>>((
  ref,
) async {
  final provId = ref.watch(selectedProvinceIdProvider);
  if (provId == null) return [];
  final repo = ref.watch(publicEventsRepositoryProvider);
  return repo.getMunicipalities(provId);
});

class SelectedMunicipalityIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? id) => state = id;
  void clear() => state = null;
}

final selectedMunicipalityIdProvider =
    NotifierProvider<SelectedMunicipalityIdNotifier, String?>(
      () => SelectedMunicipalityIdNotifier(),
    );

final publicCitiesProvider = FutureProvider<List<CityModel>>((ref) async {
  final muniId = ref.watch(selectedMunicipalityIdProvider);
  if (muniId == null) return [];
  final repo = ref.watch(publicEventsRepositoryProvider);
  return repo.getCities(muniId);
});

class SelectedCityIdNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void select(String? id) => state = id;
  void clear() => state = null;
}

final selectedCityIdProvider =
    NotifierProvider<SelectedCityIdNotifier, String?>(
      () => SelectedCityIdNotifier(),
    );

void resetPublicGeographicSelections(WidgetRef ref) {
  ref.read(selectedDepartmentIdProvider.notifier).clear();
  ref.read(selectedProvinceIdProvider.notifier).clear();
  ref.read(selectedMunicipalityIdProvider.notifier).clear();
  ref.read(selectedCityIdProvider.notifier).clear();
}

void resetPublicProvincesAndBelow(WidgetRef ref) {
  ref.read(selectedProvinceIdProvider.notifier).clear();
  ref.read(selectedMunicipalityIdProvider.notifier).clear();
  ref.read(selectedCityIdProvider.notifier).clear();
}

void resetPublicMunicipalitiesAndBelow(WidgetRef ref) {
  ref.read(selectedMunicipalityIdProvider.notifier).clear();
  ref.read(selectedCityIdProvider.notifier).clear();
}
