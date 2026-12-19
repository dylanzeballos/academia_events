part of 'week_event_list.dart';

enum EventListFilter { day, active, archived }

class WeekEventList extends ConsumerStatefulWidget {
  const WeekEventList({
    super.key,
    required this.selectedDay,
    this.fallbackEvents = const [],
  });

  final DateTime selectedDay;
  final List<EventModel> fallbackEvents;

  @override
  ConsumerState<WeekEventList> createState() => _WeekEventListState();
}

class _WeekEventListState extends ConsumerState<WeekEventList> {
  EventListFilter _currentFilter = EventListFilter.active;

  @override
  Widget build(BuildContext context) {
    // Si tienes allEventsProvider o eventsProvider global, lo usamos.
    // En caso de carga, usamos fallbackEvents para evitar parpadeos.
    final eventsAsync = ref.watch(allEventsProvider);

    return eventsAsync.when(
      loading: () => const Center(child: LoadingIndicator()),
      error: (e, _) => AppErrorState(
        message: friendlyError(e),
        onRetry: () => ref.invalidate(allEventsProvider),
      ),
      data: (allEvents) {
        final eventsToUse = allEvents.isNotEmpty
            ? allEvents
            : widget.fallbackEvents;
        final now = DateTime.now();

        // 1. Eventos solo del día seleccionado
        final dayEvents = eventsToUse.where((e) {
          return DateFormatter.rangeCoversDay(
            e.startTime,
            e.endTime,
            widget.selectedDay,
          );
        }).toList()..sort((a, b) => a.startTime.compareTo(b.startTime));

        // 2. Todos los eventos activos globales (que no han concluido)
        final activeEvents =
            eventsToUse.where((e) => !e.endTime.isBefore(now)).toList()
              ..sort((a, b) => a.startTime.compareTo(b.startTime));

        // 3. Todos los eventos archivados globales (cuya fecha final ya pasó)
        final archivedEvents =
            eventsToUse.where((e) => e.endTime.isBefore(now)).toList()
              ..sort((a, b) => b.endTime.compareTo(a.endTime));

        final List<EventModel> currentList;
        switch (_currentFilter) {
          case EventListFilter.day:
            currentList = dayEvents;
            break;
          case EventListFilter.active:
            currentList = activeEvents;
            break;
          case EventListFilter.archived:
            currentList = archivedEvents;
            break;
        }

        final isArchivedTab = _currentFilter == EventListFilter.archived;

        return Column(
          children: [
            // ── Selector de 3 Pestañas (Del Día | Activos | Archivados) ──
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: context.cardBg,
                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                  border: Border.all(
                    color: context.divider.withValues(alpha: 0.6),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _FilterTabButton(
                        label: 'Del día',
                        count: dayEvents.length,
                        isSelected: _currentFilter == EventListFilter.day,
                        onTap: () => setState(
                          () => _currentFilter = EventListFilter.day,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _FilterTabButton(
                        label: 'Activos',
                        count: activeEvents.length,
                        isSelected: _currentFilter == EventListFilter.active,
                        onTap: () => setState(
                          () => _currentFilter = EventListFilter.active,
                        ),
                      ),
                    ),
                    Expanded(
                      child: _FilterTabButton(
                        label: 'Archivados',
                        count: archivedEvents.length,
                        isSelected: _currentFilter == EventListFilter.archived,
                        onTap: () => setState(
                          () => _currentFilter = EventListFilter.archived,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // ── Listado de Eventos ──
            Expanded(
              child: currentList.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isArchivedTab
                                  ? Icons.history_rounded
                                  : (_currentFilter == EventListFilter.day
                                        ? Icons.calendar_today_outlined
                                        : Icons.event_busy_rounded),
                              size: 48,
                              color: context.textMuted.withValues(alpha: 0.5),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _emptyMessage(),
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: context.textOnBg.withValues(alpha: 0.7),
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 24),
                      itemCount: currentList.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (context, index) => _WeekEventListTile(
                        event: currentList[index],
                        isArchived: isArchivedTab,
                      ),
                    ),
            ),
          ],
        );
      },
    );
  }

  String _emptyMessage() {
    switch (_currentFilter) {
      case EventListFilter.day:
        return 'No hay eventos programados para ${DateFormatter.dayNumber(widget.selectedDay)} ${DateFormatter.shortMonth(widget.selectedDay)}';
      case EventListFilter.active:
        return 'No hay eventos activos disponibles';
      case EventListFilter.archived:
        return 'No hay eventos archivados en el historial';
    }
  }
}

class _FilterTabButton extends StatelessWidget {
  const _FilterTabButton({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: AppDurations.fast,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              label,
              style: TextStyle(
                color: isSelected ? AppColors.onPrimary : context.textMuted,
                fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                fontSize: 12,
              ),
            ),
            const SizedBox(width: 4),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.onPrimary.withValues(alpha: 0.25)
                    : context.divider.withValues(alpha: 0.6),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '$count',
                style: TextStyle(
                  color: isSelected ? AppColors.onPrimary : context.textMuted,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
