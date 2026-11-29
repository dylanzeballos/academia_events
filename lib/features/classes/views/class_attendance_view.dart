// lib/features/classes/views/class_attendance_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/class_attendance_model.dart';
import '../../../data/services/attendance_service.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/organization_provider.dart';
import '../../../shared/widgets/attendance_bar_chart.dart';
import '../../../shared/widgets/attendance_donut_chart.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../utils/class_attendance_exporter.dart';

class ClassAttendanceView extends ConsumerStatefulWidget {
  const ClassAttendanceView({
    super.key,
    required this.classId,
    required this.classTitle,
  });

  final String classId;
  final String classTitle;

  @override
  ConsumerState<ClassAttendanceView> createState() =>
      _ClassAttendanceViewState();
}

class _ClassAttendanceViewState extends ConsumerState<ClassAttendanceView> {
  bool _generalScope = true;
  String? _selectedSessionId;

  @override
  Widget build(BuildContext context) {
    final attendanceAsync = ref.watch(classAttendanceProvider(widget.classId));
    final myRole = ref.watch(myOrgRoleProvider);
    final canRecordAttendance = myRole?.canRecordAttendance ?? false;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        title: Text(
          'Asistencia',
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: attendanceAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => AppErrorState(
          message: friendlyError(e),
          onRetry: () =>
              ref.invalidate(classAttendanceProvider(widget.classId)),
        ),
        data: (data) => _ClassAttendanceContent(
          classId: widget.classId,
          classTitle: widget.classTitle,
          data: data,
          generalScope: _generalScope,
          selectedSessionId: _selectedSessionId,
          canRecordAttendance: canRecordAttendance,
          onScopeChanged: (general) {
            setState(() => _generalScope = general);
            if (general) _selectedSessionId = null;
          },
          onSessionChanged: (sessionId) {
            setState(() => _selectedSessionId = sessionId);
          },
          onExport: () => _export(context, data),
        ),
      ),
    );
  }

  Future<void> _export(BuildContext context, ClassAttendanceData data) async {
    try {
      final sessions = [...data.sessions]
        ..sort((a, b) => a.startAt.compareTo(b.startAt));
      if (_generalScope || _selectedSessionId == null || sessions.isEmpty) {
        await ClassAttendanceExporter.exportMonthly(
          data: data,
          classTitle: widget.classTitle,
        );
      } else {
        final session = sessions.firstWhere(
          (s) => s.sessionId == _selectedSessionId,
          orElse: () => sessions.last,
        );
        await ClassAttendanceExporter.exportSession(
          data: data,
          session: session,
          classTitle: widget.classTitle,
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al exportar: $e'),
            backgroundColor: context.cardBg,
          ),
        );
      }
    }
  }
}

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
                'Marcá la asistencia de esta sesión: presente, tarde o ausente.',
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

class _MetricCard extends StatelessWidget {
  const _MetricCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: context.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        side: BorderSide(color: context.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, color: color, size: 26),
            const SizedBox(height: 8),
            Text(
              value,
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(color: context.textMuted, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _StudentTile extends ConsumerStatefulWidget {
  const _StudentTile({
    required this.classId,
    required this.student,
    this.sessionId,
    this.canRecord = false,
  });

  final String classId;
  final ClassStudent student;
  final String? sessionId;
  final bool canRecord;

  @override
  ConsumerState<_StudentTile> createState() => _StudentTileState();
}

class _StudentTileState extends ConsumerState<_StudentTile> {
  bool _saving = false;

  String? get _currentStatus {
    final sessionId = widget.sessionId;
    if (sessionId == null) return null;
    return widget.student.recordForSession(sessionId)?.status;
  }

  Future<void> _mark(String status) async {
    final sessionId = widget.sessionId;
    if (sessionId == null || _saving || _currentStatus == status) return;

    setState(() => _saving = true);
    try {
      await ref
          .read(attendanceRepositoryProvider)
          .recordAttendance(
            enrollmentId: widget.student.enrollmentId,
            sessionId: sessionId,
            status: status,
          );
      ref.invalidate(classAttendanceProvider(widget.classId));
    } catch (e) {
      if (mounted) {
        final message = e is AttendanceException ? e.message : friendlyError(e);
        AppFeedback.error(context, message);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final student = widget.student;
    final currentStatus = _currentStatus;
    final rawStatus = widget.sessionId != null
        ? currentStatus
        : student.lastAttendanceStatus;

    final statusLabel = rawStatus != null
        ? switch (rawStatus) {
            'present' => 'Presente',
            'late' => 'Tarde',
            'absent' => 'Ausente',
            _ => rawStatus,
          }
        : 'Sin registrar';
    final statusColor = rawStatus == 'present'
        ? AppColors.success
        : rawStatus == 'late'
        ? AppColors.warning
        : rawStatus == 'absent'
        ? AppColors.error
        : context.textMuted;

    final checkInTime = widget.sessionId != null
        ? student.recordForSession(widget.sessionId!)?.recordedAt
        : student.lastCheckInTime;
    final enrollmentEditable =
        student.enrollmentStatus == 'active' ||
        student.enrollmentStatus == 'approved';
    final showMarking = widget.canRecord && enrollmentEditable;

    return Card(
      color: context.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        side: BorderSide(color: context.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 20,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.15),
                  child: Text(
                    student.fullName.isNotEmpty
                        ? student.fullName[0].toUpperCase()
                        : '?',
                    style: const TextStyle(
                      color: AppColors.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        student.fullName.isEmpty
                            ? 'Estudiante'
                            : student.fullName,
                        style: TextStyle(
                          color: context.textOnBg,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${student.sessionsAttended}/${student.sessionsTotal} '
                        'sesiones asistidas',
                        style: TextStyle(
                          color: context.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (checkInTime != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        DateFormatter.hourMin(checkInTime),
                        style: TextStyle(
                          color: context.textMuted,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            if (showMarking) ...[
              const Divider(height: 20),
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.3,
                child: Row(
                  children: [
                    Expanded(
                      child: _AttendanceChoice(
                        label: 'Presente',
                        icon: Icons.check_circle_outline,
                        color: AppColors.success,
                        selected: currentStatus == 'present',
                        enabled: !_saving,
                        onTap: () => _mark('present'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _AttendanceChoice(
                        label: 'Tarde',
                        icon: Icons.schedule_outlined,
                        color: AppColors.warning,
                        selected: currentStatus == 'late',
                        enabled: !_saving,
                        onTap: () => _mark('late'),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: _AttendanceChoice(
                        label: 'Ausente',
                        icon: Icons.cancel_outlined,
                        color: AppColors.error,
                        selected: currentStatus == 'absent',
                        enabled: !_saving,
                        onTap: () => _mark('absent'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _AttendanceChoice extends StatelessWidget {
  const _AttendanceChoice({
    required this.label,
    required this.icon,
    required this.color,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final Color color;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: 'Marcar $label',
      child: Material(
        color: selected ? color.withValues(alpha: 0.14) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: enabled ? onTap : null,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: selected ? color : context.divider,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  icon,
                  size: 16,
                  color: selected ? color : context.textMuted,
                ),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: selected ? color : context.textOnBg,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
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

class _EmptyBox extends StatelessWidget {
  const _EmptyBox({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(icon, size: 48, color: context.textMuted),
          const SizedBox(height: 12),
          Text(
            text,
            textAlign: TextAlign.center,
            style: TextStyle(color: context.textMuted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}
