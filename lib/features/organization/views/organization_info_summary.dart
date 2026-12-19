part of 'organization_detail_view.dart';

class _OrganizationReadOnlyInfo extends StatelessWidget {
  const _OrganizationReadOnlyInfo({
    required this.organization,
    required this.hasLocation,
    required this.hasStyles,
    required this.selectedStyleNames,
    required this.isAdmin,
    required this.canDelete,
    required this.onEdit,
    required this.onDelete,
  });

  final dynamic organization;
  final bool hasLocation;
  final bool hasStyles;
  final String selectedStyleNames;
  final bool isAdmin;
  final bool canDelete;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final org = organization;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppSectionCard(
          title: 'Datos de la academia',
          icon: Icons.badge_outlined,
          children: [
            _InfoRow(label: 'Nombre', value: org.name),
            if (org.legalName != null && org.legalName!.isNotEmpty)
              _InfoRow(label: 'Nombre legal', value: org.legalName!),
            if (org.description != null && org.description!.isNotEmpty)
              _InfoRow(label: 'Descripción', value: org.description!),
            if (org.email != null && org.email!.isNotEmpty)
              _InfoRow(label: 'Correo electrónico', value: org.email!),
            if (org.phoneNumber != null && org.phoneNumber!.isNotEmpty)
              _InfoRow(label: 'Teléfono', value: org.phoneNumber!),
            if (org.websiteUrl != null && org.websiteUrl!.isNotEmpty)
              _InfoRow(label: 'Website', value: org.websiteUrl!),
          ],
        ),
        if (hasLocation) ...[
          const SizedBox(height: 12),
          AppSectionCard(
            title: 'Ubicación',
            icon: Icons.place_outlined,
            children: [
              if (org.locationName != null && org.locationName!.isNotEmpty)
                _InfoRow(label: 'Sede', value: org.locationName!),
              if (org.latitude != null && org.longitude != null)
                _InfoRow(
                  label: 'Coordenadas',
                  value:
                      '${org.latitude!.toStringAsFixed(5)}, ${org.longitude!.toStringAsFixed(5)}',
                ),
            ],
          ),
        ],
        if (hasStyles) ...[
          const SizedBox(height: 12),
          AppSectionCard(
            title: 'Estilos que enseña',
            icon: Icons.music_note_rounded,
            children: [
              Text(
                selectedStyleNames,
                style: TextStyle(color: context.textOnBg, fontSize: 14),
              ),
            ],
          ),
        ],
        const SizedBox(height: 24),
        if (isAdmin)
          AppButton(
            label: 'Editar información',
            onPressed: onEdit,
            icon: Icons.edit_outlined,
            isOutlined: true,
          ),
        if (canDelete) ...[
          const SizedBox(height: 12),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
            ),
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline, size: 18),
            label: const Text('Eliminar academia'),
          ),
        ],
      ],
    );
  }
}
