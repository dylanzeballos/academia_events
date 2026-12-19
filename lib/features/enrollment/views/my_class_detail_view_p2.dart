part of 'my_class_detail_view.dart';

class _ActivePassCard extends StatelessWidget {
  const _ActivePassCard({required this.pass});

  final ClassPassModel pass;

  @override
  Widget build(BuildContext context) {
    final daysLeft = pass.endsAt.difference(DateTime.now()).inDays;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.success.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.success.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.verified_outlined, color: AppColors.success, size: 20),
              SizedBox(width: 8),
              Text(
                'Pase activo',
                style: TextStyle(
                  color: AppColors.success,
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            pass.isVip
                ? 'Pase VIP de la academia'
                : pass.isMonthly
                ? 'Pase mensual de la clase'
                : pass.passType == 'session'
                ? 'Pase de 1 sesión'
                : 'Pase de sesiones',
            style: TextStyle(
              color: AppColors.success,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Vence el ${_formatDate(pass.endsAt)} · quedan $daysLeft días.',
            style: TextStyle(color: context.textMuted, fontSize: 13),
          ),
          if (pass.totalSessions > 0) ...[
            const SizedBox(height: 4),
            Text(
              'Te quedan ${pass.remainingSessions} de ${pass.totalSessions} '
              'sesiones.',
              style: TextStyle(color: context.textMuted, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  static String _formatDate(DateTime d) {
    final local = d.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(local.day)}/${two(local.month)}/${local.year}';
  }
}

/// Historial paginado: se carga solo si el estudiante lo abre.
class _PastSessionsSection extends ConsumerStatefulWidget {
  const _PastSessionsSection({
    required this.enrollment,
    required this.attendance,
  });

  final ClassEnrollmentModel enrollment;
  final List<AttendanceModel> attendance;

  @override
  ConsumerState<_PastSessionsSection> createState() =>
      _PastSessionsSectionState();
}

class _PastSessionsSectionState extends ConsumerState<_PastSessionsSection> {
  static const int _pageSize = 10;
  int _limit = _pageSize;
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    if (!_expanded) {
      return Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          icon: const Icon(Icons.history_rounded, size: 18),
          label: const Text('Ver sesiones anteriores'),
          style: TextButton.styleFrom(foregroundColor: AppColors.primary),
          onPressed: () => setState(() => _expanded = true),
        ),
      );
    }

    final pastAsync = ref.watch(
      classSessionsPageProvider((
        classId: widget.enrollment.danceClassId,
        limit: _limit,
        upcomingOnly: false,
        pastOnly: true,
      )),
    );

    final attendanceBySession = <String, AttendanceModel>{
      for (final a in widget.attendance) a.sessionId: a,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _SectionTitle(
          icon: Icons.history_rounded,
          title: 'Sesiones anteriores',
        ),
        const SizedBox(height: 8),
        pastAsync.when(
          loading: () => const LoadingIndicator(),
          error: (e, _) => Text(
            friendlyError(e),
            style: TextStyle(color: context.textMuted),
          ),
          data: (page) {
            if (page.sessions.isEmpty) {
              return Text(
                'Todavía no hay sesiones anteriores.',
                style: TextStyle(color: context.textMuted, fontSize: 14),
              );
            }
            return Column(
              children: [
                for (final session in page.sessions)
                  _SessionTile(
                    session: session,
                    attendance: attendanceBySession[session.id],
                  ),
                if (page.hasMore)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.expand_more_rounded, size: 18),
                      label: const Text('Ver más sesiones anteriores'),
                      onPressed: () => setState(() => _limit += _pageSize),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.icon, required this.title});

  final IconData icon;
  final String title;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: TextStyle(
            color: context.textOnBg,
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session, required this.attendance});

  final DanceClassSessionModel session;
  final AttendanceModel? attendance;

  @override
  Widget build(BuildContext context) {
    final att = attendance;
    final statusColor = att == null
        ? context.textMuted
        : att.isLate
        ? AppColors.warning
        : att.isPresent
        ? AppColors.success
        : AppColors.error;

    return Card(
      color: context.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        side: BorderSide(color: context.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Row(
          children: [
            Icon(
              session.isCancelled ? Icons.event_busy : Icons.event,
              color: session.isCancelled ? AppColors.error : AppColors.primary,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatDate(session.sessionDate),
                    style: TextStyle(
                      color: context.textOnBg,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${_formatTime(session.startAt)} - ${_formatTime(session.endAt)}',
                    style: TextStyle(color: context.textMuted, fontSize: 12),
                  ),
                ],
              ),
            ),
            if (att != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.circle, size: 8, color: statusColor),
                    const SizedBox(width: 6),
                    Text(
                      att.statusDisplayName,
                      style: TextStyle(
                        color: statusColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              )
            else
              Text(
                session.isCancelled ? session.statusDisplayName : 'Pendiente',
                style: TextStyle(
                  color: session.isCancelled
                      ? AppColors.error
                      : context.textMuted,
                  fontSize: 12,
                ),
              ),
          ],
        ),
      ),
    );
  }

  static String _formatDate(DateTime d) {
    final local = d.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${local.year}-${two(local.month)}-${two(local.day)}';
  }

  static String _formatTime(DateTime d) {
    final local = d.toLocal();
    String two(int v) => v.toString().padLeft(2, '0');
    return '${two(local.hour)}:${two(local.minute)}';
  }
}
