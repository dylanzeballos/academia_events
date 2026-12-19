part of 'admin_dashboard_view.dart';

extension _AdminDashboardCategoryActions on _AdminDashboardViewState {
  Widget _eventActions(Map<String, dynamic> row) {
    final id = row['id']?.toString() ?? '';
    final title = row['title']?.toString() ?? 'este evento';
    final suspended = _readStatus(row) == 'suspended';
    return Align(
      alignment: Alignment.centerLeft,
      child: _action(
        suspended ? 'Reactivar evento' : 'Suspender evento',
        suspended ? Icons.play_circle_outline : Icons.pause_circle_outline,
        () => _setEventSuspension(id, title, !suspended),
      ),
    );
  }

  Widget _categoryActions(Map<String, dynamic> row) {
    final active = row['is_active'] != false;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        _action('Editar', Icons.edit_outlined, () => _openCategoryForm(row)),
        _action(
          active ? 'Desactivar' : 'Activar',
          active ? Icons.pause_circle_outline : Icons.play_circle_outline,
          () => _toggleCategory(row),
        ),
      ],
    );
  }

  Future<void> _openCategoryForm([Map<String, dynamic>? category]) async {
    final payload = await showEventCategoryDialog(context, category: category);
    if (payload == null || !mounted) return;

    try {
      await _service.saveEventCategory(
        id: payload['id'] as String?,
        name: payload['name'] as String,
        isActive: payload['isActive'] as bool,
      );
      await _refresh();
      if (mounted) {
        AppFeedback.success(
          context,
          category == null ? 'Categoría creada.' : 'Categoría actualizada.',
        );
      }
    } catch (error) {
      if (mounted) AppFeedback.error(context, friendlyError(error));
    }
  }

  Future<void> _toggleCategory(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;
    final active = row['is_active'] != false;
    final name = row['name']?.toString() ?? 'esta categoría';

    if (active) {
      final ok = await showAppConfirm(
        context,
        title: 'Desactivar categoría',
        message:
            '¿Desactivar "$name"? Dejará de aparecer en filtros y en el alta '
            'de eventos. Los eventos existentes la conservan.',
        confirmLabel: 'Desactivar',
        isDangerous: true,
        icon: Icons.pause_circle_outline,
      );
      if (!ok) return;
    }

    await _run(() => _service.setEventCategoryActive(id, !active));
  }

  Future<void> _setEventSuspension(
    String id,
    String title,
    bool suspended,
  ) async {
    final ok = await showAppConfirm(
      context,
      title: suspended ? 'Suspender evento' : 'Reactivar evento',
      message: suspended
          ? '¿Suspender "$title"? Dejará de estar visible para el público.'
          : '¿Reactivar "$title"? Volverá a estar visible para el público.',
      confirmLabel: suspended ? 'Suspender' : 'Reactivar',
      isDangerous: suspended,
      icon: suspended ? Icons.pause_circle_outline : Icons.play_circle_outline,
    );
    if (!ok) return;
    await _run(
      () => _service.moderateEvent(id, suspended ? 'suspended' : 'approved'),
    );
    ref.invalidate(organizationsWithEventsProvider);
    ref.invalidate(weekEventsProvider);
    ref.invalidate(allEventsProvider);
  }
}
