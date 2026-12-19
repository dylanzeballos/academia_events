part of 'organization_detail_view.dart';

class _OrganizationEditForm extends StatelessWidget {
  const _OrganizationEditForm({
    required this.organization,
    required this.nameCtrl,
    required this.legalNameCtrl,
    required this.descCtrl,
    required this.emailCtrl,
    required this.websiteCtrl,
    required this.onPhoneChanged,
    required this.selectedLatLng,
    required this.onPickLocation,
    required this.danceCategoriesAsync,
    required this.selectedDanceIds,
    required this.onDanceSelected,
    required this.onSave,
    required this.onCancel,
  });

  final dynamic organization;
  final TextEditingController nameCtrl;
  final TextEditingController legalNameCtrl;
  final TextEditingController descCtrl;
  final TextEditingController emailCtrl;
  final TextEditingController websiteCtrl;
  final ValueChanged<String> onPhoneChanged;
  final LatLng? selectedLatLng;
  final VoidCallback onPickLocation;
  final AsyncValue<List<DanceCategoryModel>> danceCategoriesAsync;
  final Set<String> selectedDanceIds;
  final void Function(String id, bool selected) onDanceSelected;
  final VoidCallback onSave;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionLabel('Datos generales'),
        const SizedBox(height: 8),
        TextFormField(
          controller: nameCtrl,
          style: TextStyle(color: context.textOnBg),
          validator: AppValidators.eventTitle,
          decoration: InputDecoration(
            labelText: 'Nombre *',
            labelStyle: TextStyle(color: context.textMuted),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: legalNameCtrl,
          style: TextStyle(color: context.textOnBg),
          decoration: InputDecoration(
            labelText: 'Nombre legal',
            labelStyle: TextStyle(color: context.textMuted),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: descCtrl,
          maxLines: 3,
          style: TextStyle(color: context.textOnBg),
          decoration: InputDecoration(
            labelText: 'Descripción',
            labelStyle: TextStyle(color: context.textMuted),
          ),
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: emailCtrl,
          keyboardType: TextInputType.emailAddress,
          style: TextStyle(color: context.textOnBg),
          decoration: InputDecoration(
            labelText: 'Correo electrónico',
            labelStyle: TextStyle(color: context.textMuted),
          ),
        ),
        const SizedBox(height: 12),
        AppPhoneNumberField(
          initialValue: organization.phoneNumber ?? '',
          onChanged: onPhoneChanged,
          labelText: 'Teléfono',
          hintText: 'Ingresa el número',
        ),
        const SizedBox(height: 12),
        TextFormField(
          controller: websiteCtrl,
          keyboardType: TextInputType.url,
          style: TextStyle(color: context.textOnBg),
          decoration: InputDecoration(
            labelText: 'Website',
            labelStyle: TextStyle(color: context.textMuted),
          ),
        ),
        const SizedBox(height: 20),
        const _SectionLabel('Ubicación'),
        const SizedBox(height: 8),
        const GeographicLocationPicker(),
        const SizedBox(height: 16),
        OutlinedButton.icon(
          onPressed: onPickLocation,
          style: OutlinedButton.styleFrom(
            foregroundColor: context.textOnBg,
            side: BorderSide(color: context.divider),
            minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
            ),
          ),
          icon: const Icon(Icons.map_outlined),
          label: Text(
            selectedLatLng == null
                ? 'Seleccionar ubicación en el mapa'
                : 'Cambiar ubicación en el mapa',
          ),
        ),
        if (selectedLatLng != null) ...[
          const SizedBox(height: 8),
          Text(
            'Coordenadas: '
            '${selectedLatLng!.latitude.toStringAsFixed(5)}, '
            '${selectedLatLng!.longitude.toStringAsFixed(5)}',
            style: TextStyle(color: context.textMuted, fontSize: 12),
          ),
        ],
        const SizedBox(height: 20),
        Text(
          'Estilos de baile',
          style: TextStyle(
            color: context.textOnBg,
            fontSize: 14,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Elige los estilos que ofrece la academia. Sirven para el filtro '
          'de estilos aunque no tenga eventos.',
          style: TextStyle(color: context.textMuted, fontSize: 12),
        ),
        const SizedBox(height: 8),
        danceCategoriesAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Center(
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
          ),
          error: (_, _) => Text(
            'No se pudieron cargar los estilos.',
            style: TextStyle(color: context.textMuted, fontSize: 12),
          ),
          data: (categories) => Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final category in categories)
                FilterChip(
                  selectedColor: AppColors.primary.withValues(alpha: 0.15),
                  checkmarkColor: AppColors.primary,
                  label: Text(
                    category.name,
                    style: TextStyle(
                      color: selectedDanceIds.contains(category.id)
                          ? AppColors.primary
                          : context.textOnBg,
                    ),
                  ),
                  selected: selectedDanceIds.contains(category.id),
                  onSelected: (selected) =>
                      onDanceSelected(category.id, selected),
                ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: AppButton(
                label: 'Guardar',
                onPressed: onSave,
                icon: Icons.save,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: AppButton(
                label: 'Cancelar',
                onPressed: onCancel,
                isOutlined: true,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
