part of 'class_detail_view.dart';

class _SessionsTab extends ConsumerStatefulWidget {
  const _SessionsTab();

  @override
  ConsumerState<_SessionsTab> createState() => _SessionsTabState();
}

class _SessionsTabState extends ConsumerState<_SessionsTab> {
  static const int _upcomingPageSize = 20;
  static const int _pastPageSize = 10;
  int _upcomingLimit = _upcomingPageSize;
  int _pastLimit = _pastPageSize;
  bool _showPast = false;

  @override
  Widget build(BuildContext context) {
    final classId = ref.watch(selectedClassIdProvider);
    final myRole = ref.watch(myOrgRoleProvider);
    final canManage = myRole?.canCancelSession ?? false;

    if (classId == null) {
      return AppEmptyState(
        icon: Icons.calendar_today_outlined,
        title: 'Selecciona una clase',
        message: 'Abre una clase para ver sus sesiones.',
      );
    }

    final upcomingAsync = ref.watch(
      classSessionsPageProvider((
        classId: classId,
        limit: _upcomingLimit,
        upcomingOnly: true,
        pastOnly: false,
      )),
    );

    return upcomingAsync.when(
      loading: () => const LoadingIndicator(),
      error: (e, _) => AppErrorState(message: friendlyError(e)),
      data: (page) {
        final upcoming = page.sessions;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Próximas sesiones',
                    style: TextStyle(
                      color: context.textOnBg,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (canManage)
                  IconButton(
                    tooltip: 'Generar sesiones',
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(
                      Icons.autorenew_rounded,
                      size: 18,
                      color: AppColors.primary,
                    ),
                    onPressed: () => _generateSessions(context),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (upcoming.isEmpty)
              _NoUpcomingSessions(
                canManage: canManage,
                onGenerate: () => _generateSessions(context),
              )
            else ...[
              for (final session in upcoming)
                _SessionTile(session: session, canManage: canManage),
              if (page.hasMore)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.expand_more_rounded, size: 18),
                    label: const Text('Ver más sesiones próximas'),
                    onPressed: () =>
                        setState(() => _upcomingLimit += _upcomingPageSize),
                  ),
                ),
            ],
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: Icon(
                  _showPast ? Icons.expand_less : Icons.history_rounded,
                  size: 18,
                ),
                label: Text(
                  _showPast
                      ? 'Ocultar sesiones anteriores'
                      : 'Ver sesiones anteriores',
                ),
                style: TextButton.styleFrom(foregroundColor: AppColors.primary),
                onPressed: () => setState(() => _showPast = !_showPast),
              ),
            ),
            if (_showPast)
              _PastSessionsList(
                classId: classId,
                canManage: canManage,
                limit: _pastLimit,
                onLoadMore: () => setState(() => _pastLimit += _pastPageSize),
              ),
          ],
        );
      },
    );
  }

  Future<void> _generateSessions(BuildContext context) async {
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
    if (!context.mounted) return;
    AppFeedback.success(context, 'Sesiones generadas.');
  }
}

/// Sesiones pasadas, paginadas y de la más reciente a la más vieja.
class _PastSessionsList extends ConsumerWidget {
  const _PastSessionsList({
    required this.classId,
    required this.canManage,
    required this.limit,
    required this.onLoadMore,
  });

  final String classId;
  final bool canManage;
  final int limit;
  final VoidCallback onLoadMore;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pastAsync = ref.watch(
      classSessionsPageProvider((
        classId: classId,
        limit: limit,
        upcomingOnly: false,
        pastOnly: true,
      )),
    );

    return pastAsync.when(
      loading: () => const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(
          child: SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: AppColors.primary,
            ),
          ),
        ),
      ),
      error: (e, _) => Text(
        friendlyError(e),
        style: TextStyle(color: context.textMuted, fontSize: 12),
      ),
      data: (page) {
        if (page.sessions.isEmpty) {
          return Text(
            'Todavía no hay sesiones anteriores.',
            style: TextStyle(color: context.textMuted, fontSize: 13),
          );
        }
        return Column(
          children: [
            for (final session in page.sessions)
              _SessionTile(session: session, canManage: canManage),
            if (page.hasMore)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.expand_more_rounded, size: 18),
                  label: const Text('Ver más sesiones anteriores'),
                  onPressed: onLoadMore,
                ),
              ),
          ],
        );
      },
    );
  }
}

class _NoUpcomingSessions extends StatelessWidget {
  const _NoUpcomingSessions({
    required this.canManage,
    required this.onGenerate,
  });

  final bool canManage;
  final VoidCallback onGenerate;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.cardBg,
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: context.divider),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.event_busy_outlined,
                size: 20,
                color: context.textMuted,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'No hay sesiones próximas',
                      style: TextStyle(
                        color: context.textOnBg,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Genera las sesiones desde los horarios para que los '
                      'estudiantes puedan comprar su acceso.',
                      style: TextStyle(
                        color: context.textMuted,
                        fontSize: 12.5,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (canManage) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              icon: const Icon(Icons.autorenew_rounded, size: 18),
              label: const Text('Generar sesiones'),
              onPressed: onGenerate,
            ),
          ],
        ],
      ),
    );
  }
}
