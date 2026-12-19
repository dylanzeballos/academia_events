part of 'class_detail_view.dart';

class _PublicationCard extends ConsumerStatefulWidget {
  const _PublicationCard({required this.danceClass});

  final dynamic danceClass;

  @override
  ConsumerState<_PublicationCard> createState() => _PublicationCardState();
}

class _PublicationCardState extends ConsumerState<_PublicationCard> {
  bool _busy = false;

  bool get _isPublished => widget.danceClass.isPublished as bool;

  Future<void> _confirmationThen(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _publish() async {
    final ok = await showAppConfirm(
      context,
      title: 'Publicar clase',
      message:
          'Tu suscripción está activa. '
          '"${widget.danceClass.title}" quedará visible para el público.',
      confirmLabel: 'Publicar',
    );
    if (!ok || !mounted) return;

    await _confirmationThen(() async {
      try {
        await ref.read(danceClassRepositoryProvider).updateClass(
          widget.danceClass.id,
          {'status': 'published'},
        );
        _refresh();
        if (mounted) AppFeedback.success(context, 'Clase publicada.');
      } catch (e) {
        if (mounted) AppFeedback.error(context, friendlyError(e));
      }
    });
  }

  Future<void> _unpublish() async {
    final ok = await showAppConfirm(
      context,
      title: 'Despublicar clase',
      message:
          '¿Despublicar "${widget.danceClass.title}"? Dejará de ser visible.',
      confirmLabel: 'Despublicar',
      isDangerous: true,
    );
    if (!ok || !mounted) return;

    await _confirmationThen(() async {
      try {
        await ref.read(danceClassRepositoryProvider).updateClass(
          widget.danceClass.id,
          {'status': 'draft'},
        );
        _refresh();
        if (mounted) AppFeedback.success(context, 'Clase despublicada.');
      } catch (e) {
        if (mounted) AppFeedback.error(context, friendlyError(e));
      }
    });
  }

  void _refresh() {
    ref.invalidate(classPublicationStatusProvider(widget.danceClass.id));
    ref.invalidate(selectedClassProvider);
    ref.invalidate(orgClassesProvider);
  }

  @override
  Widget build(BuildContext context) {
    final statusAsync = ref.watch(
      classPublicationStatusProvider(widget.danceClass.id),
    );

    return AppSectionCard(
      title: 'Publicación',
      icon: Icons.publish_outlined,
      trailing: _isPublished
          ? const _Chip(label: 'Publicada', color: AppColors.success)
          : const _Chip(label: 'Borrador', color: AppColors.warning),
      children: [
        statusAsync.when(
          loading: () => Row(
            children: [
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Consultando estado de publicación…',
                style: TextStyle(color: context.textMuted, fontSize: 12.5),
              ),
            ],
          ),
          error: (e, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                friendlyError(e),
                style: TextStyle(
                  color: context.textMuted,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text('Reintentar'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => ref.invalidate(
                    classPublicationStatusProvider(widget.danceClass.id),
                  ),
                ),
              ),
            ],
          ),
          data: (status) => _body(context, status),
        ),
      ],
    );
  }

  Widget _body(BuildContext context, ClassPublicationStatus status) {
    if (_isPublished) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'La clase es visible para el público.',
            style: TextStyle(
              color: context.textMuted,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            icon: const Icon(Icons.unpublished_outlined, size: 18),
            label: const Text('Despublicar'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
            ),
            onPressed: _busy ? null : _unpublish,
          ),
        ],
      );
    }

    if (!status.monthlyMembership) {
      return _message(
        context,
        icon: Icons.lock_clock_outlined,
        color: AppColors.warning,
        text:
            'Para publicar la clase necesitas la suscripción mensual activa de '
            'la academia.',
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Publicar clases está incluido en tu suscripción: no se cobra un '
          'pago adicional.',
          style: TextStyle(
            color: context.textMuted,
            fontSize: 12.5,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        _publishButton(context),
      ],
    );
  }

  Widget _publishButton(BuildContext context) {
    return FilledButton.icon(
      icon: const Icon(Icons.publish, size: 18),
      label: const Text('Publicar'),
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
        minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
      ),
      onPressed: _busy ? null : _publish,
    );
  }

  Widget _message(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String text,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: color),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: context.textMuted,
              fontSize: 12.5,
              height: 1.45,
            ),
          ),
        ),
      ],
    );
  }
}
