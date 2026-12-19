part of 'class_detail_view.dart';

class _ScheduleTile extends ConsumerWidget {
  const _ScheduleTile({required this.schedule, required this.onEditCustom});

  final DanceClassScheduleModel schedule;
  final ValueChanged<String> onEditCustom;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = schedule;
    final myRole = ref.watch(myOrgRoleProvider);
    final canManage = myRole?.canManageSchedules ?? false;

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
          backgroundColor: AppColors.primary.withValues(alpha: 0.15),
          child: const Icon(
            Icons.schedule_rounded,
            color: AppColors.primary,
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                s.dayName,
                style: TextStyle(
                  color: context.textOnBg,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            if (!s.isActive)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: AppColors.warning.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: const Text(
                  'Inactivo',
                  style: TextStyle(
                    color: AppColors.warning,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
          ],
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${s.startTime} - ${s.endTime}',
              style: TextStyle(color: context.textMuted, fontSize: 13),
            ),
            if (s.startDate != null || s.endDate != null)
              Text(
                '${s.startDate != null ? '${s.startDate!.day.toString().padLeft(2, '0')}/${s.startDate!.month.toString().padLeft(2, '0')}/${s.startDate!.year}' : 'desde'} - ${s.endDate != null ? '${s.endDate!.day.toString().padLeft(2, '0')}/${s.endDate!.month.toString().padLeft(2, '0')}/${s.endDate!.year}' : 'sin fin'}',
                style: TextStyle(color: context.textMuted, fontSize: 12),
              ),
            if (s.locationOverride != null)
              Text(
                'Ubicación: ${s.locationOverride!['location_name'] ?? 'asignada'}',
                style: TextStyle(color: context.textMuted, fontSize: 12),
              ),
          ],
        ),
        trailing: canManage
            ? PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: context.textMuted, size: 20),
                color: context.cardBg,
                onSelected: onEditCustom,
                itemBuilder: (_) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Text(
                      'Editar',
                      style: TextStyle(color: context.textOnBg),
                    ),
                  ),
                  PopupMenuItem(
                    value: 'toggle',
                    child: Text(
                      s.isActive ? 'Desactivar' : 'Activar',
                      style: TextStyle(color: context.textOnBg),
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text(
                      'Eliminar',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
                ],
              )
            : null,
      ),
    );
  }
}
