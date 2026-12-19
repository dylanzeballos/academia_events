part of 'schedule_class_card.dart';

/// Marca de estado no publicada. No depende solo del color: ícono + texto.
class _DraftTag extends StatelessWidget {
  const _DraftTag();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      decoration: BoxDecoration(
        color: AppColors.warning.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.edit_note_rounded,
            size: 10,
            color: AppColors.warning,
          ),
          const SizedBox(width: 2),
          Text(
            'Borrador',
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 9,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
