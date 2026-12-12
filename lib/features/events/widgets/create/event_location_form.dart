import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/theme_extensions.dart';
import '../../../../providers/events_provider.dart';

class EventLocationForm extends ConsumerWidget {
  const EventLocationForm({
    super.key,
    required this.locationNameController,
    required this.addressController,
    required this.selectedLatLng,
    required this.onMapTap,
    required this.selectedDepartmentId,
    required this.selectedProvinceId,
    required this.selectedMunicipalityId,
    required this.selectedCityId,
    required this.onDepartmentChanged,
    required this.onProvinceChanged,
    required this.onMunicipalityChanged,
    required this.onCityChanged,
    this.isTheatreEvent = false,
  });

  final TextEditingController locationNameController;
  final TextEditingController addressController;
  final LatLng selectedLatLng;
  final VoidCallback onMapTap;
  final bool isTheatreEvent;

  final String? selectedDepartmentId;
  final String? selectedProvinceId;
  final String? selectedMunicipalityId;
  final String? selectedCityId;

  final ValueChanged<String?> onDepartmentChanged;
  final ValueChanged<String?> onProvinceChanged;
  final ValueChanged<String?> onMunicipalityChanged;
  final ValueChanged<String?> onCityChanged;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final departmentsAsync = ref.watch(departmentsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Ubicación y división territorial',
          style: TextStyle(
            color: context.textOnBg,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),

        departmentsAsync.when(
          data: (deps) => DropdownButtonFormField<String>(
            initialValue: selectedDepartmentId,
            dropdownColor: context.cardBg,
            style: TextStyle(color: context.textOnBg),
            decoration: InputDecoration(
              labelText: 'Departamento *',
              labelStyle: TextStyle(color: context.textMuted),
            ),
            items: deps
                .map(
                  (d) => DropdownMenuItem(
                    value: d['id'] as String,
                    child: Text(
                      d['name'] as String,
                      style: TextStyle(color: context.textOnBg),
                    ),
                  ),
                )
                .toList(),
            onChanged: onDepartmentChanged,
            validator: (v) => v == null ? 'Seleccioná un departamento' : null,
          ),
          loading: () =>
              const LinearProgressIndicator(color: AppColors.primary),
          error: (_, _) => const SizedBox.shrink(),
        ),
        const SizedBox(height: 12),

        if (selectedDepartmentId != null)
          ref
              .watch(provincesProvider(selectedDepartmentId!))
              .when(
                data: (provinces) => DropdownButtonFormField<String>(
                  key: ValueKey(selectedDepartmentId),
                  initialValue: selectedProvinceId,
                  dropdownColor: context.cardBg,
                  style: TextStyle(color: context.textOnBg),
                  decoration: InputDecoration(
                    labelText: 'Provincia',
                    labelStyle: TextStyle(color: context.textMuted),
                  ),
                  items: provinces
                      .map(
                        (p) => DropdownMenuItem(
                          value: p['id'] as String,
                          child: Text(
                            p['name'] as String,
                            style: TextStyle(color: context.textOnBg),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: onProvinceChanged,
                ),
                loading: () =>
                    const LinearProgressIndicator(color: AppColors.primary),
                error: (_, _) => const SizedBox.shrink(),
              ),
        if (selectedDepartmentId != null) const SizedBox(height: 12),

        if (selectedProvinceId != null)
          ref
              .watch(municipalitiesProvider(selectedProvinceId!))
              .when(
                data: (munis) => DropdownButtonFormField<String>(
                  key: ValueKey(selectedProvinceId),
                  initialValue: selectedMunicipalityId,
                  dropdownColor: context.cardBg,
                  style: TextStyle(color: context.textOnBg),
                  decoration: InputDecoration(
                    labelText: 'Municipio',
                    labelStyle: TextStyle(color: context.textMuted),
                  ),
                  items: munis
                      .map(
                        (m) => DropdownMenuItem(
                          value: m['id'] as String,
                          child: Text(
                            m['name'] as String,
                            style: TextStyle(color: context.textOnBg),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: onMunicipalityChanged,
                ),
                loading: () =>
                    const LinearProgressIndicator(color: AppColors.primary),
                error: (_, _) => const SizedBox.shrink(),
              ),
        if (selectedProvinceId != null) const SizedBox(height: 12),

        if (selectedMunicipalityId != null)
          ref
              .watch(citiesProvider(selectedMunicipalityId!))
              .when(
                data: (cities) => DropdownButtonFormField<String>(
                  key: ValueKey(selectedMunicipalityId),
                  initialValue: selectedCityId,
                  dropdownColor: context.cardBg,
                  style: TextStyle(color: context.textOnBg),
                  decoration: InputDecoration(
                    labelText: 'Ciudad',
                    labelStyle: TextStyle(color: context.textMuted),
                  ),
                  items: cities
                      .map(
                        (c) => DropdownMenuItem(
                          value: c['id'] as String,
                          child: Text(
                            c['name'] as String,
                            style: TextStyle(color: context.textOnBg),
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: onCityChanged,
                ),
                loading: () =>
                    const LinearProgressIndicator(color: AppColors.primary),
                error: (_, _) => const SizedBox.shrink(),
              ),
        const SizedBox(height: 16),

        TextFormField(
          controller: locationNameController,
          maxLength: 80,
          readOnly: isTheatreEvent,
          style: TextStyle(color: context.textOnBg),
          decoration: InputDecoration(
            labelText: isTheatreEvent
                ? 'Recinto / Teatro seleccionado'
                : 'Lugar / nombre del salón *',
            hintText: 'Ej. Salón de Eventos Los Arcos',
            counterText: '',
            labelStyle: TextStyle(color: context.textMuted),
          ),
          validator: (v) {
            if (isTheatreEvent) return null;
            if (v == null || v.trim().isEmpty) {
              return 'Indicá el nombre del salón o lugar';
            }
            return null;
          },
        ),
        const SizedBox(height: 12),

        TextFormField(
          controller: addressController,
          maxLength: 120,
          style: TextStyle(color: context.textOnBg),
          decoration: InputDecoration(
            labelText: 'Dirección exacta *',
            hintText: 'Ej. Av. Heroínas #456',
            counterText: '',
            labelStyle: TextStyle(color: context.textMuted),
          ),
          validator: (v) => (v == null || v.trim().isEmpty)
              ? 'Ingresá la dirección del evento'
              : null,
        ),
        const SizedBox(height: 16),

        Text(
          'Ubicación exacta en el mapa',
          style: TextStyle(
            color: context.textOnBg,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: onMapTap,
          icon: const Icon(Icons.map_outlined),
          label: const Text('Seleccionar ubicación en el mapa'),
          style: OutlinedButton.styleFrom(
            foregroundColor: context.textOnBg,
            side: BorderSide(color: context.divider),
            minimumSize: const Size.fromHeight(48),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Ubicación seleccionada: '
          '${selectedLatLng.latitude.toStringAsFixed(5)}, '
          '${selectedLatLng.longitude.toStringAsFixed(5)}',
          style: TextStyle(color: context.textMuted, fontSize: 12),
        ),
      ],
    );
  }
}
