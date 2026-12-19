part of 'organization_detail_view.dart';

class _OrganizationGallerySection extends StatelessWidget {
  const _OrganizationGallerySection({
    required this.galleryAsync,
    required this.pendingImages,
    required this.isAdmin,
    required this.editing,
    required this.onAdd,
    required this.onDelete,
    required this.onRemovePending,
  });

  final AsyncValue<List<OrganizationImageModel>> galleryAsync;
  final List<XFile> pendingImages;
  final bool isAdmin;
  final bool editing;
  final VoidCallback onAdd;
  final ValueChanged<OrganizationImageModel> onDelete;
  final ValueChanged<int> onRemovePending;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Galería de la academia',
                style: TextStyle(
                  color: context.textOnBg,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (isAdmin && editing)
              IconButton(
                tooltip: 'Agregar imágenes',
                onPressed: onAdd,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                color: AppColors.primary,
              ),
          ],
        ),
        galleryAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          ),
          error: (error, _) => Text(
            'No se pudo cargar la galería: $error',
            style: TextStyle(color: context.textMuted),
          ),
          data: (images) => images.isEmpty
              ? Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    'Todavía no hay imágenes adicionales.',
                    style: TextStyle(color: context.textMuted),
                  ),
                )
              : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 1,
                  ),
                  itemCount: images.length,
                  itemBuilder: (context, index) => _GalleryImageTile(
                    image: images[index],
                    canDelete: isAdmin,
                    onDelete: () => onDelete(images[index]),
                  ),
                ),
        ),
        if (pendingImages.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            '${pendingImages.length} imagen(es) pendiente(s) de guardar',
            style: TextStyle(color: context.textMuted, fontSize: 12),
          ),
          const SizedBox(height: 8),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1,
            ),
            itemCount: pendingImages.length,
            itemBuilder: (context, index) {
              final image = pendingImages[index];
              return Stack(
                fit: StackFit.expand,
                children: [
                  Image.file(File(image.path), fit: BoxFit.cover),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: IconButton(
                      onPressed: () => onRemovePending(index),
                      icon: const Icon(Icons.close),
                      color: Colors.white,
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                        padding: const EdgeInsets.all(4),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }
}
