part of 'class_attendance_view.dart';

class _GeneralSection extends StatelessWidget {
  const _GeneralSection({required this.data, required this.sessions});

  final ClassAttendanceData data;
  final List<SessionStats> sessions;

  @override
  Widget build(BuildContext context) {
    final totalPresent = sessions.fold<int>(0, (a, s) => a + s.present);
    final totalLate = sessions.fold<int>(0, (a, s) => a + s.late);
    final totalAbsent = sessions.fold<int>(0, (a, s) => a + s.absent);
    final totalPending = sessions.fold<int>(0, (a, s) => a + s.pending);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                icon: Icons.meeting_room_outlined,
                label: 'Capacidad',
                value: data.capacity?.toString() ?? '—',
                color: AppColors.secondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                icon: Icons.group_outlined,
                label: 'Inscritos',
                value: '${data.enrolled}',
                color: AppColors.primary,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                icon: Icons.task_alt_outlined,
                label: 'Asistencias',
                value: '${totalPresent + totalLate}',
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                icon: Icons.event_busy_outlined,
                label: 'Ausencias',
                value: '$totalAbsent',
                color: AppColors.error,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _chartCard(
          context,
          'Distribución de asistencia',
          child: AttendanceDonutChart(
            centerTop: '${totalPresent + totalLate}',
            centerBottom: 'asistencias',
            slices: [
              if (totalPresent > 0)
                AttendanceSlice(
                  value: totalPresent.toDouble(),
                  color: AppColors.success,
                  label: 'Presente',
                ),
              if (totalLate > 0)
                AttendanceSlice(
                  value: totalLate.toDouble(),
                  color: AppColors.warning,
                  label: 'Tarde',
                ),
              if (totalAbsent > 0)
                AttendanceSlice(
                  value: totalAbsent.toDouble(),
                  color: AppColors.error,
                  label: 'Ausente',
                ),
              if (totalPending > 0)
                AttendanceSlice(
                  value: totalPending.toDouble(),
                  color: context.textMuted.withValues(alpha: 0.5),
                  label: 'Pendiente',
                ),
            ],
          ),
        ),
        if (sessions.isNotEmpty) ...[
          const SizedBox(height: 12),
          _chartCard(
            context,
            'Asistencia por sesión (${sessions.length})',
            child: AttendanceBarChart(
              groups: [
                for (final s in sessions)
                  AttendanceBarGroup(
                    label: DateFormatter.dayMonth(s.sessionDate),
                    values: [
                      if (s.present > 0)
                        AttendanceBarValue(
                          value: s.present.toDouble(),
                          color: AppColors.success,
                        ),
                      if (s.late > 0)
                        AttendanceBarValue(
                          value: s.late.toDouble(),
                          color: AppColors.warning,
                        ),
                      if (s.absent > 0)
                        AttendanceBarValue(
                          value: s.absent.toDouble(),
                          color: AppColors.error,
                        ),
                    ],
                  ),
              ],
              legends: const [
                AttendanceBarLegend(
                  label: 'Presente',
                  color: AppColors.success,
                ),
                AttendanceBarLegend(label: 'Tarde', color: AppColors.warning),
                AttendanceBarLegend(label: 'Ausente', color: AppColors.error),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _SessionSection extends StatelessWidget {
  const _SessionSection({
    required this.session,
    required this.capacity,
    required this.enrolled,
    required this.sessionsList,
  });

  final SessionStats session;
  final int? capacity;
  final int enrolled;
  final List<SessionStats> sessionsList;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                icon: Icons.task_alt_outlined,
                label: 'Presentes',
                value: '${session.present}',
                color: AppColors.success,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                icon: Icons.schedule_outlined,
                label: 'Tarde',
                value: '${session.late}',
                color: AppColors.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _MetricCard(
                icon: Icons.event_busy_outlined,
                label: 'Ausentes',
                value: '${session.absent}',
                color: AppColors.error,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _MetricCard(
                icon: Icons.pending_actions_outlined,
                label: 'Pendientes',
                value: '${session.pending}',
                color: context.textMuted.withValues(alpha: 0.5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _chartCard(
          context,
          'Estado de la sesión',
          child: AttendanceDonutChart(
            centerTop: '${session.present + session.late}',
            centerBottom: 'asistieron',
            slices: [
              if (session.present > 0)
                AttendanceSlice(
                  value: session.present.toDouble(),
                  color: AppColors.success,
                  label: 'Presente',
                ),
              if (session.late > 0)
                AttendanceSlice(
                  value: session.late.toDouble(),
                  color: AppColors.warning,
                  label: 'Tarde',
                ),
              if (session.absent > 0)
                AttendanceSlice(
                  value: session.absent.toDouble(),
                  color: AppColors.error,
                  label: 'Ausente',
                ),
              if (session.pending > 0)
                AttendanceSlice(
                  value: session.pending.toDouble(),
                  color: context.textMuted.withValues(alpha: 0.5),
                  label: 'Pendiente',
                ),
            ],
          ),
        ),
      ],
    );
  }
}

Widget _chartCard(BuildContext context, String title, {required Widget child}) {
  return Card(
    color: context.cardBg,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      side: BorderSide(color: context.divider),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(color: context.textMuted, fontSize: 13)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    ),
  );
}
