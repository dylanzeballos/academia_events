part of 'class_attendance_view.dart';

class _ClassAttendanceContent extends ConsumerWidget {
  const _ClassAttendanceContent({
    required this.classId,
    required this.classTitle,
    required this.data,
    required this.generalScope,
    required this.selectedSessionId,
    required this.canRecordAttendance,
    required this.onScopeChanged,
    required this.onSessionChanged,
    required this.onExport,
  });

  final String classId;
  final String classTitle;
  final ClassAttendanceData data;
  final bool generalScope;
  final String? selectedSessionId;
  final bool canRecordAttendance;
  final ValueChanged<bool> onScopeChanged;
  final ValueChanged<String> onSessionChanged;
  final VoidCallback onExport;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final sessions = [...data.sessions]
      ..sort((a, b) => a.sessionDate.compareTo(b.sessionDate));

    var selected = sessions.lastOrNull;
    if (selectedSessionId != null) {
      selected = sessions
          .where((s) => s.sessionId == selectedSessionId)
          .firstOrNull;
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async => ref.invalidate(classAttendanceProvider(classId)),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _scopeSelector(context),
            const SizedBox(height: 16),

            if (!generalScope && sessions.isNotEmpty) ...[
              DropdownButtonFormField<String>(
                initialValue: selected?.sessionId,
                dropdownColor: context.cardBg,
                style: TextStyle(color: context.textOnBg),
                decoration: InputDecoration(
                  labelText: 'Sesión',
                  labelStyle: TextStyle(color: context.textMuted),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                    borderSide: BorderSide(color: context.divider),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                    borderSide: BorderSide(color: context.divider),
                  ),
                ),
                items: [
                  for (final s in sessions)
                    DropdownMenuItem<String>(
                      value: s.sessionId,
                      child: Text(
                        _sessionLabel(s),
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: context.textOnBg),
                      ),
                    ),
                ],
                onChanged: (v) {
                  if (v != null) onSessionChanged(v);
                },
              ),
              const SizedBox(height: 16),
            ],

            if (generalScope)
              _GeneralSection(data: data, sessions: sessions)
            else if (selected != null)
              _SessionSection(
                session: selected,
                capacity: data.capacity,
                enrolled: data.enrolled,
                sessionsList: sessions,
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 32),
                child: Center(
                  child: Text(
                    'No hay sesiones para esta clase.',
                    style: TextStyle(color: context.textMuted),
                  ),
                ),
              ),

            const SizedBox(height: 24),
            OutlinedButton.icon(
              onPressed: onExport,
              icon: const Icon(Icons.table_chart_outlined),
              label: const Text('Exportar a Excel'),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.textOnBg,
                side: BorderSide(color: context.divider),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                ),
              ),
            ),
            const SizedBox(height: 24),

            _sectionTitle(context, 'Inscritos (${data.students.length})'),
            if (!generalScope &&
                selected != null &&
                canRecordAttendance &&
                selected.status != 'cancelled') ...[
              const SizedBox(height: 4),
              Text(
                'Marca la asistencia de esta sesión: presente, tarde o ausente.',
                style: TextStyle(
                  color: context.textMuted,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ],
            const SizedBox(height: 12),
            if (data.students.isEmpty)
              const _EmptyBox(
                icon: Icons.group_outlined,
                text: 'Todavía no hay estudiantes inscritos.',
              )
            else
              for (final s in data.students) ...[
                _StudentTile(
                  classId: classId,
                  student: s,
                  sessionId: generalScope ? null : selected?.sessionId,
                  canRecord:
                      canRecordAttendance &&
                      !generalScope &&
                      selected != null &&
                      selected.status != 'cancelled',
                ),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _scopeSelector(BuildContext context) {
    return Card(
      color: context.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        side: BorderSide(color: context.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Row(
          children: [
            Expanded(
              child: _ScopeButton(
                label: 'Resumen general',
                icon: Icons.assessment_outlined,
                selected: generalScope,
                onTap: () => onScopeChanged(true),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: _ScopeButton(
                label: 'Por sesión',
                icon: Icons.calendar_month_outlined,
                selected: !generalScope,
                onTap: () => onScopeChanged(false),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _sessionLabel(SessionStats s) {
    return '${DateFormatter.capitalize(DateFormatter.shortDay(s.sessionDate))} '
        '${DateFormatter.dayMonth(s.sessionDate)} · '
        '${DateFormat('HH:mm').format(s.startAt.toLocal())}';
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        color: context.textOnBg,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    );
  }
}

class _ScopeButton extends StatelessWidget {
  const _ScopeButton({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      child: AnimatedContainer(
        duration: AppDurations.fast,
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primary.withValues(alpha: 0.15)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 18,
              color: selected ? AppColors.primary : context.textMuted,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: selected ? AppColors.primary : context.textMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
