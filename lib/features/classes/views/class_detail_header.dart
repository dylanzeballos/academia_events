part of 'class_detail_view.dart';

/// Cabecera de la clase: portada (o bloque con ícono), título y chips de
/// ritmo/estado. Reemplaza al círculo con la inicial.
class _ClassHeader extends StatelessWidget {
  const _ClassHeader({required this.danceClass});

  final dynamic danceClass;

  @override
  Widget build(BuildContext context) {
    final coverUrl = danceClass.coverImageUrl as String?;
    final published = danceClass.isPublished as bool;
    final genre = danceClass.danceCategoryName as String?;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          child: AspectRatio(
            aspectRatio: 16 / 7,
            child: (coverUrl != null && coverUrl.isNotEmpty)
                ? Image.network(
                    coverUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => _coverFallback(context),
                  )
                : _coverFallback(context),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          danceClass.title,
          style: TextStyle(
            color: context.textOnBg,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            if (genre != null && genre.isNotEmpty)
              _Tag(
                label: genre,
                icon: Icons.music_note_rounded,
                color: AppColors.primary,
              ),
            _Tag(
              label: published ? 'Publicada' : 'Borrador',
              icon: published ? Icons.public : Icons.edit_note_rounded,
              color: published ? AppColors.success : AppColors.warning,
            ),
          ],
        ),
      ],
    );
  }

  Widget _coverFallback(BuildContext context) {
    return Container(
      color: AppColors.primary.withValues(alpha: 0.10),
      child: const Center(
        child: Icon(
          Icons.music_note_rounded,
          size: 36,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

class _Tag extends StatelessWidget {
  const _Tag({required this.label, required this.icon, required this.color});

  final String label;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

/// Publicación de la clase: pago por QR desde la propia academia o, si ya
/// está pagada / publicada, la acción directa.
class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
