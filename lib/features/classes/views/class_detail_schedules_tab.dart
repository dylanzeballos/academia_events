part of 'class_detail_view.dart';

class _SchedulesTab extends ConsumerWidget {
  const _SchedulesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final schedulesAsync = ref.watch(classSchedulesProvider);
    final myRole = ref.watch(myOrgRoleProvider);
    final canManage = myRole?.canManageSchedules ?? false;

    return schedulesAsync.when(
      loading: () => const LoadingIndicator(),
      error: (e, _) => AppErrorState(message: friendlyError(e)),
      data: (schedules) {
        if (schedules.isEmpty) {
          return AppEmptyState(
            icon: Icons.schedule_outlined,
            title: 'Sin horarios definidos',
            message: 'Crea un horario para generar las sesiones de la clase.',
            actionLabel: canManage ? 'Crear horario' : null,
            onAction: canManage
                ? () => _addScheduleAndGenerate(context, ref)
                : null,
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    schedules.length == 1
                        ? '1 horario semanal'
                        : '${schedules.length} horarios semanales',
                    style: TextStyle(
                      color: context.textOnBg,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (canManage)
                  FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary.withValues(
                        alpha: 0.12,
                      ),
                      foregroundColor: AppColors.primary,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: () => _addScheduleAndGenerate(context, ref),
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: const Text('Agregar horario'),
                  ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Cada horario genera sesiones automáticamente.',
              style: TextStyle(color: context.textMuted, fontSize: 12),
            ),
            const SizedBox(height: 12),
            for (final s in schedules)
              _ScheduleTile(
                schedule: s,
                onEditCustom: (val) {
                  if (val == 'edit') _editSchedule(context, ref, s);
                  if (val == 'toggle') _toggleSchedule(context, ref, s);
                  if (val == 'delete') _deleteSchedule(context, ref, s);
                },
              ),
          ],
        );
      },
    );
  }

  Future<void> _addScheduleAndGenerate(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final result = await showScheduleDialog(
      context,
      classStart: ref.read(selectedClassProvider).value?.startTime,
      classEnd: ref.read(selectedClassProvider).value?.endTime,
    );
    if (result == null || !context.mounted) return;

    final repo = ref.read(danceClassRepositoryProvider);
    final danceClass = ref.read(selectedClassProvider).value;
    await repo.createSchedule({
      ...result.toJson(),
      'dance_class_id': danceClass?.id,
    });
    await _generateSessions(ref);
    if (!context.mounted) return;
    ref.invalidate(classSchedulesProvider);
    AppFeedback.success(context, 'Horario agregado y sesiones generadas.');
  }

  Future<void> _generateSessions(WidgetRef ref) async {
    final repo = ref.read(danceClassRepositoryProvider);
    final danceClass = ref.read(selectedClassProvider).value;
    if (danceClass == null) return;
    final periodStart = danceClass.startTime ?? DateTime.now();
    final periodEnd =
        danceClass.endTime ?? periodStart.add(const Duration(days: 90));
    await repo.generateSessions(
      classId: danceClass.id,
      startDate: periodStart,
      endDate: periodEnd,
    );
    ref.invalidate(classSessionsPageProvider);
    ref.invalidate(orgStatsProvider);
  }

  Future<void> _editSchedule(
    BuildContext context,
    WidgetRef ref,
    DanceClassScheduleModel s,
  ) async {
    final result = await showScheduleDialog(
      context,
      existing: s,
      classStart: ref.read(selectedClassProvider).value?.startTime,
      classEnd: ref.read(selectedClassProvider).value?.endTime,
    );
    if (result == null || !context.mounted) return;

    final repo = ref.read(danceClassRepositoryProvider);
    await repo.updateSchedule(s.id, result.toJson());

    await repo.clearUpcomingSessionsForSchedule(s.id);
    await _generateSessions(ref);
    if (!context.mounted) return;
    ref.invalidate(classSchedulesProvider);
    ref.invalidate(classSessionsPageProvider);
    AppFeedback.success(context, 'Horario actualizado.');
  }

  Future<void> _toggleSchedule(
    BuildContext context,
    WidgetRef ref,
    DanceClassScheduleModel s,
  ) async {
    final repo = ref.read(danceClassRepositoryProvider);
    await repo.updateSchedule(s.id, {'is_active': !s.isActive});
    ref.invalidate(classSchedulesProvider);
    ref.invalidate(classSessionsPageProvider);
    ref.invalidate(orgStatsProvider);
  }

  Future<void> _deleteSchedule(
    BuildContext context,
    WidgetRef ref,
    DanceClassScheduleModel s,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: context.cardBg,
        title: Text(
          'Eliminar horario',
          style: TextStyle(color: context.textOnBg),
        ),
        content: Text(
          '¿Eliminar ${s.dayName} ${s.startTime}-${s.endTime}?',
          style: TextStyle(color: context.textMuted),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Eliminar',
              style: TextStyle(color: AppColors.error),
            ),
          ),
        ],
      ),
    );
    if (confirm != true || !context.mounted) return;
    final repo = ref.read(danceClassRepositoryProvider);
    await repo.deleteSchedule(s.id);
    ref.invalidate(classSchedulesProvider);
    ref.invalidate(classSessionsPageProvider);
    ref.invalidate(orgStatsProvider);
  }
}
