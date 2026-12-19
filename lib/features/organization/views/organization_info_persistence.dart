part of 'organization_detail_view.dart';

Future<void> _deleteOrganizationGalleryImage(
  BuildContext context,
  WidgetRef ref,
  dynamic organization,
  OrganizationImageModel image,
) async {
  final shouldDelete = await showAppConfirm(
    context,
    title: 'Eliminar imagen',
    message: 'Esta imagen se eliminará de la galería.',
    confirmLabel: 'Eliminar',
    isDangerous: true,
  );
  if (shouldDelete != true) return;

  try {
    await ref
        .read(organizationRepositoryProvider)
        .deleteOrganizationImage(image);
    ref.invalidate(organizationImagesProvider(organization.id));
  } catch (_) {
    if (context.mounted) {
      AppFeedback.error(
        context,
        'No se pudo eliminar la imagen. Intenta de nuevo.',
      );
    }
  }
}

Future<void> _persistOrganizationChanges({
  required dynamic repo,
  required String orgId,
  required Map<String, dynamic> data,
  required Uint8List? logoBytes,
  required String? logoExtension,
  required Uint8List? coverBytes,
  required String? coverExtension,
  required List<XFile> pendingGalleryImages,
  required List<String> danceCategoryIds,
}) async {
  await repo.updateOrganization(orgId, data);

  if (logoBytes != null && logoExtension != null) {
    await repo.uploadLogoForOrg(
      orgId: orgId,
      bytes: logoBytes,
      extension: logoExtension,
    );
  }

  if (coverBytes != null && coverExtension != null) {
    await repo.uploadCoverForOrg(
      orgId: orgId,
      bytes: coverBytes,
      extension: coverExtension,
    );
  }

  for (final image in pendingGalleryImages) {
    await repo.addOrganizationImage(
      orgId: orgId,
      bytes: await File(image.path).readAsBytes(),
      extension: image.path.split('.').last,
    );
  }

  await repo.setOrganizationDanceCategories(orgId, danceCategoryIds);
}
