part of 'week_calendar_view.dart';

class _WeekCalendarViewState extends ConsumerState<WeekCalendarView> {
  _ScheduleView _view = _ScheduleView.week;
  bool _searchOpen = false;

  void _selectDay(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    ref.read(selectedDayProvider.notifier).setDay(date);
    ref.read(selectedWeekProvider.notifier).setWeek(date);
  }

  void _shiftWeek(int delta) {
    final currentWeek = ref.read(selectedWeekProvider);
    final nextWeek = currentWeek.add(Duration(days: 7 * delta));
    ref.read(selectedWeekProvider.notifier).setWeek(nextWeek);

    final days = DateFormatter.weekDays(nextWeek);
    final currentDay = ref.read(selectedDayProvider);
    // `weekDays` empieza en domingo y `DateTime.weekday` va de 1 (lunes) a
    // 7 (domingo): el índice correcto es weekday % 7.
    final index = (currentDay.weekday % 7).clamp(0, days.length - 1);
    ref.read(selectedDayProvider.notifier).setDay(days[index]);
  }

  void _goToday() {
    final now = DateTime.now();
    ref.read(selectedWeekProvider.notifier).setWeek(now);
    ref.read(selectedDayProvider.notifier).setDay(now);
  }

  Future<void> _refresh() async {
    ref.invalidate(weekEventsProvider);
    ref.invalidate(timelineEventsProvider);
    ref.invalidate(dayEventsProvider);
    ref.invalidate(organizationsWithEventsProvider);
    try {
      await ref.read(
        _view == _ScheduleView.agenda
            ? timelineEventsProvider.future
            : weekEventsProvider.future,
      );
    } catch (_) {
      // El error se muestra en la vista.
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDay = ref.watch(selectedDayProvider);
    final selectedWeek = ref.watch(selectedWeekProvider);
    final eventsAsync = _view == _ScheduleView.week
        ? ref.watch(weekEventsProvider)
        : ref.watch(timelineEventsProvider);
    final filters = ref.watch(eventFiltersProvider);
    final weekDays = DateFormatter.weekDays(selectedWeek);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isCurrentWeek = DateUtils.isSameDay(
      DateFormatter.startOfWeek(selectedWeek),
      DateFormatter.startOfWeek(now),
    );
    final visibleWeekDays = isCurrentWeek
        ? weekDays
              .where(
                (day) =>
                    !DateTime(day.year, day.month, day.day).isBefore(today),
              )
              .toList()
        : weekDays;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            _header(context, selectedWeek),
            if (_view == _ScheduleView.week) _weekNavigator(context, weekDays),
            const _AcademyStrip(),
            const EventFiltersBar(),
            Divider(height: 1, color: context.divider),
            Expanded(
              child: eventsAsync.when(
                loading: () => const LoadingIndicator(),
                error: (e, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.paddingLarge),
                    child: AppErrorState(
                      message: 'No se pudo cargar el horario. $e',
                      onRetry: _refresh,
                    ),
                  ),
                ),
                data: (events) {
                  if (_view == _ScheduleView.week) {
                    return WeekColumns(
                      weekDays: visibleWeekDays,
                      events: events,
                      selectedDay: selectedDay,
                      heightPerHour: 48,
                      hourMarkStep: 6,
                      onDaySelected: _selectDay,
                      autoScrollToEarliest: true,
                      showDayStrip: true,
                      emptyMessage: isCurrentWeek
                          ? 'No hay eventos próximos esta semana'
                          : 'No hay eventos esta semana',
                    );
                  }
                  return _AgendaView(
                    events: events,
                    hasActiveFilters: filters.hasActiveFilters,
                    onRefresh: _refresh,
                    onClearFilters: () =>
                        ref.read(eventFiltersProvider.notifier).reset(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, DateTime selectedWeek) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: _searchOpen
                ? const EventSearchBar(
                    hintText: 'Buscar eventos, academias o estilos...',
                    compact: true,
                    autoFocus: true,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _view == _ScheduleView.agenda ? 'Eventos' : 'Horario',
                        style: TextStyle(
                          color: context.textOnBg,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _view == _ScheduleView.agenda
                            ? 'Próximos y concluidos por fecha'
                            : DateFormatter.capitalize(
                                DateFormatter.monthYear(selectedWeek),
                              ),
                        style: TextStyle(
                          color: context.textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
          ),
          IconButton(
            tooltip: _searchOpen ? 'Cerrar búsqueda' : 'Buscar',
            icon: Icon(
              _searchOpen ? Icons.close_rounded : Icons.search_rounded,
            ),
            color: context.textMuted,
            onPressed: () {
              if (_searchOpen) {
                ref.read(eventFiltersProvider.notifier).setSearchQuery('');
              }
              setState(() => _searchOpen = !_searchOpen);
            },
          ),
          IconButton(
            tooltip: 'Actualizar horario',
            icon: const Icon(Icons.refresh_rounded),
            color: context.textMuted,
            onPressed: _refresh,
          ),
          if (!_searchOpen) ...[
            if (_view == _ScheduleView.week)
              TextButton(
                onPressed: _goToday,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
                child: const Text('Hoy'),
              ),
            ScheduleViewToggle(
              showingWeek: _view == _ScheduleView.week,
              onToggle: () => setState(
                () => _view = _view == _ScheduleView.week
                    ? _ScheduleView.agenda
                    : _ScheduleView.week,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _weekNavigator(BuildContext context, List<DateTime> weekDays) {
    final first = weekDays.first;
    final last = weekDays.last;
    final range = first.month == last.month
        ? '${first.day} – ${last.day} de ${DateFormatter.capitalize(DateFormatter.monthYear(first))}'
        : '${first.day} ${DateFormatter.shortMonth(first)} – '
              '${last.day} ${DateFormatter.shortMonth(last)}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 2),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Semana anterior',
            icon: const Icon(Icons.chevron_left_rounded),
            color: context.textOnBg,
            onPressed: () => _shiftWeek(-1),
          ),
          Expanded(
            child: Text(
              range,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Semana siguiente',
            icon: const Icon(Icons.chevron_right_rounded),
            color: context.textOnBg,
            onPressed: () => _shiftWeek(1),
          ),
        ],
      ),
    );
  }
}
