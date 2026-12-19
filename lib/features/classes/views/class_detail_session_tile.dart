part of 'class_detail_view.dart';

class _SessionTile extends ConsumerWidget {
  const _SessionTile({required this.session, required this.canManage});

  final DanceClassSessionModel session;
  final bool canManage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dateStr =
        '${session.sessionDate.day.toString().padLeft(2, '0')}/${session.sessionDate.month.toString().padLeft(2, '0')}/${session.sessionDate.year}';
    final startStr =
        '${session.startAt.hour.toString().padLeft(2, '0')}:${session.startAt.minute.toString().padLeft(2, '0')}';
    final endStr =
        '${session.endAt.hour.toString().padLeft(2, '0')}:${session.endAt.minute.toString().padLeft(2, '0')}';

    Color statusColor;
    switch (session.status) {
      case 'scheduled':
        statusColor = AppColors.primary;
        break;
      case 'completed':
        statusColor = AppColors.success;
        break;
      case 'cancelled':
        statusColor = AppColors.error;
        break;
      default:
        statusColor = context.textMuted;
    }

    return Card(
      color: context.cardBg,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        side: BorderSide(color: context.divider),
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: statusColor.withValues(alpha: 0.15),
          child: Icon(
            session.isCompleted
                ? Icons.check
                : session.isCancelled
                ? Icons.close
                : Icons.calendar_today,
            color: statusColor,
            size: 18,
          ),
        ),
        title: Text(
          dateStr,
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.w500,
          ),
        ),
        subtitle: Text(
          '$startStr - $endStr',
          style: TextStyle(color: context.textMuted, fontSize: 13),
        ),
        trailing: canManage && session.isScheduled
            ? PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: context.textMuted, size: 20),
                color: context.cardBg,
                onSelected: (value) async {
                  final repo = ref.read(danceClassRepositoryProvider);
                  if (value == 'complete') {
                    await repo.completeSession(session.id);
                    ref.invalidate(classSessionsPageProvider);
                  } else if (value == 'cancel') {
                    final reasonCtrl = TextEditingController();
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (_) => AlertDialog(
                        backgroundColor: context.cardBg,
                        title: Text(
                          'Cancelar sesión',
                          style: TextStyle(color: context.textOnBg),
                        ),
                        content: TextField(
                          controller: reasonCtrl,
                          style: TextStyle(color: context.textOnBg),
                          decoration: InputDecoration(
                            hintText: 'Razón (opcional)',
                            hintStyle: TextStyle(color: context.textMuted),
                          ),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context, false),
                            child: const Text('No'),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context, true),
                            child: const Text(
                              'Cancelar',
                              style: TextStyle(color: AppColors.error),
                            ),
                          ),
                        ],
                      ),
                    );
                    if (confirm == true) {
                      await repo.cancelSession(
                        sessionId: session.id,
                        reason: reasonCtrl.text.trim().isEmpty
                            ? null
                            : reasonCtrl.text.trim(),
                      );
                      ref.invalidate(classSessionsPageProvider);
                    }
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'complete',
                    child: Text(
                      'Marcar completada',
                      style: TextStyle(color: context.textOnBg),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'cancel',
                    child: Text(
                      'Cancelar',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              )
            : Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: statusColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  session.statusDisplayName,
                  style: TextStyle(
                    color: statusColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
      ),
    );
  }
}
