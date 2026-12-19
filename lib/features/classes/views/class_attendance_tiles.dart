part of 'class_attendance_view.dart';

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
