part of 'student_class_schedule_view.dart';

enum StudentScheduleMode { agenda, week }

class StudentClassScheduleControls extends StatelessWidget {
  const StudentClassScheduleControls({
    super.key,
    required this.selectedDay,
    required this.mode,
    required this.onDaySelected,
    required this.onModeChanged,
    required this.onWeekChanged,
  });

  final DateTime selectedDay;
  final StudentScheduleMode mode;
  final ValueChanged<DateTime> onDaySelected;
  final ValueChanged<StudentScheduleMode> onModeChanged;
  final ValueChanged<int> onWeekChanged;

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final days = DateFormatter.weekDays(selectedDay);
    final first = days.first;
    final last = days.last;
    final range = first.month == last.month
        ? '${first.day}–${last.day} ${DateFormatter.shortMonth(last)}'
        : '${first.day} ${DateFormatter.shortMonth(first)} – '
              '${last.day} ${DateFormatter.shortMonth(last)}';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 2),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Semana anterior',
                onPressed: () => onWeekChanged(-1),
                icon: const Icon(Icons.chevron_left_rounded),
                color: context.textOnBg,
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
                onPressed: () => onWeekChanged(1),
                icon: const Icon(Icons.chevron_right_rounded),
                color: context.textOnBg,
              ),
              TextButton(
                onPressed: () => onDaySelected(DateTime.now()),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(44, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: const Text('Hoy'),
              ),
              ScheduleViewToggle(
                showingWeek: mode == StudentScheduleMode.week,
                onToggle: () => onModeChanged(
                  mode == StudentScheduleMode.week
                      ? StudentScheduleMode.agenda
                      : StudentScheduleMode.week,
                ),
              ),
            ],
          ),
        ),
        if (mode == StudentScheduleMode.agenda)
          SizedBox(
            height: 60,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: Row(
                children: [
                  for (final day in days)
                    Expanded(
                      child: _ScheduleDayChip(
                        day: day,
                        selected: _sameDay(day, selectedDay),
                        today: _sameDay(day, DateTime.now()),
                        onTap: () => onDaySelected(day),
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _ScheduleDayChip extends StatelessWidget {
  const _ScheduleDayChip({
    required this.day,
    required this.selected,
    required this.today,
    required this.onTap,
  });

  final DateTime day;
  final bool selected;
  final bool today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Semantics(
        button: true,
        selected: selected,
        label: '${DateFormatter.shortDay(day)} ${day.day}',
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            height: 52,
            decoration: BoxDecoration(
              color: selected
                  ? AppColors.primary
                  : today
                  ? AppColors.primary.withValues(alpha: 0.08)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected
                    ? AppColors.primary
                    : today
                    ? AppColors.primary.withValues(alpha: 0.35)
                    : context.divider,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  DateFormatter.shortDay(day).substring(0, 2),
                  style: TextStyle(
                    color: selected ? AppColors.onPrimary : context.textMuted,
                    fontSize: 9,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${day.day}',
                  style: TextStyle(
                    color: selected
                        ? AppColors.onPrimary
                        : today
                        ? AppColors.primary
                        : context.textOnBg,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class StudentClassAgenda extends StatelessWidget {
  const StudentClassAgenda({
    super.key,
    required this.day,
    required this.entries,
    required this.onOpenClass,
    this.accessFor,
    this.showOrganization = false,
    this.emptyMessage = 'No hay clases este día.',
  });

  final DateTime day;
  final List<OrgScheduleEntry> entries;
  final ValueChanged<String> onOpenClass;
  final ClassAccess? Function(String classId)? accessFor;
  final bool showOrganization;
  final String emptyMessage;

  int _weekday(DateTime date) => date.weekday % 7;

  int _minutes(String value) {
    final parts = value.trim().split(':');
    if (parts.length < 2) return 0;
    final hour = int.tryParse(parts[0]) ?? 0;
    final minute = int.tryParse(parts[1].split(' ').first) ?? 0;
    return hour * 60 + minute;
  }

  @override
  Widget build(BuildContext context) {
    final todaysEntries =
        entries
            .where((entry) => entry.schedule.dayOfWeek == _weekday(day))
            .toList()
          ..sort(
            (a, b) =>
                _minutes(a.schedule.startTime)
                    .compareTo(_minutes(b.schedule.startTime)),
          );

    if (todaysEntries.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            emptyMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.textMuted,
              fontSize: 13,
              height: 1.4,
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: todaysEntries.length + 1,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        if (index == 0) {
          return _StudentAgendaHeader(day: day, count: todaysEntries.length);
        }
        final entry = todaysEntries[index - 1];
        final classId = entry.danceClass.id;
        final access = accessFor?.call(classId);
        return _StudentClassAgendaRow(
          entry: entry,
          access: access,
          showOrganization: showOrganization,
          onTap: () => onOpenClass(classId),
        );
      },
    );
  }
}
