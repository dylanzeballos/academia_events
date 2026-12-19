part of 'my_class_detail_view.dart';

class _CancelButton extends ConsumerStatefulWidget {
  const _CancelButton({required this.enrollment});

  final ClassEnrollmentModel enrollment;

  @override
  ConsumerState<_CancelButton> createState() => _CancelButtonState();
}

class _CancelButtonState extends ConsumerState<_CancelButton> {
  @override
  Widget build(BuildContext context) {
    final actionState = ref.watch(enrollmentActionProvider);
    final canCancel = widget.enrollment.isActive;

    if (actionState.isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: AppColors.primary),
      );
    }

    return Column(
      children: [
        if (actionState.error != null) ...[
          Text(
            actionState.error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.error, fontSize: 13),
          ),
          const SizedBox(height: 12),
        ],
        if (canCancel)
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              padding: const EdgeInsets.symmetric(vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
              ),
            ),
            onPressed: () => _confirmCancel(context),
            icon: const Icon(Icons.remove_circle_outline),
            label: const Text('Quitar de mi horario'),
          ),
      ],
    );
  }

  Future<void> _confirmCancel(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: context.cardBg,
        title: Text(
          'Quitar de mi horario',
          style: TextStyle(color: context.textOnBg),
        ),
        content: Text(
          '¿Seguro que quieres quitar esta clase de tu horario? '
          'Puedes volver a anotarte cuando quieras.',
          style: TextStyle(color: context.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text('No', style: TextStyle(color: context.textMuted)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.error,
              foregroundColor: AppColors.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Sí, quitar'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    final success = await ref
        .read(enrollmentActionProvider.notifier)
        .cancel(widget.enrollment.id);

    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Clase quitada de tu horario.'
                : 'No se pudo quitar la clase.',
          ),
          behavior: SnackBarBehavior.floating,
          backgroundColor: context.cardBg,
        ),
      );
  }
}
