part of 'organization_members_view.dart';

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.member,
    required this.isAdmin,
    required this.isOwner,
    required this.canChangeRoles,
    this.onRoleChanged,
    this.onRemove,
  });

  final OrganizationMemberWithProfile member;
  final bool isAdmin;
  final bool isOwner;
  final bool canChangeRoles;
  final ValueChanged<String>? onRoleChanged;
  final VoidCallback? onRemove;

  static const String _removeValue = '__remove';

  Color get _roleColor {
    if (isOwner) return AppColors.warning;
    return switch (member.member.role) {
      MemberRole.admin => AppColors.primary,
      MemberRole.instructor => AppColors.success,
      _ => AppColors.primary,
    };
  }

  @override
  Widget build(BuildContext context) {
    final initials = member.profileName.length >= 2
        ? '${member.profileName[0]}${member.profileName[member.profileName.length - 1]}'
        : member.profileName;
    final color = _roleColor;
    final canEdit = isAdmin && !isOwner;

    return Card(
      color: context.cardBg,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        side: BorderSide(color: context.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
        child: Row(
          children: [
            CircleAvatar(
              radius: 20,
              backgroundColor: color.withValues(alpha: 0.15),
              child: Text(
                initials.toUpperCase(),
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    member.profileName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textOnBg,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      member.member.role.displayName,
                      style: TextStyle(
                        color: color,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (canEdit)
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, color: context.textMuted, size: 20),
                color: context.cardBg,
                tooltip: 'Opciones de ${member.profileName}',
                onSelected: (value) {
                  if (value == _removeValue) {
                    onRemove?.call();
                    return;
                  }
                  onRoleChanged?.call(value);
                },
                itemBuilder: (menuContext) => [
                  if (canChangeRoles && onRoleChanged != null) ...[
                    const PopupMenuItem<String>(
                      enabled: false,
                      height: 30,
                      child: Text(
                        'Cambiar rol',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    for (final role in MemberRole.values)
                      if (!role.isOwner)
                        PopupMenuItem(
                          value: role.value,
                          child: Row(
                            children: [
                              SizedBox(
                                width: 20,
                                child: member.member.role == role
                                    ? const Icon(
                                        Icons.check_rounded,
                                        size: 16,
                                        color: AppColors.primary,
                                      )
                                    : null,
                              ),
                              Text(
                                role.displayName,
                                style: TextStyle(color: context.textOnBg),
                              ),
                            ],
                          ),
                        ),
                    if (onRemove != null) const PopupMenuDivider(),
                  ],
                  if (onRemove != null)
                    PopupMenuItem(
                      value: _removeValue,
                      child: const Row(
                        children: [
                          Icon(
                            Icons.person_remove_outlined,
                            size: 18,
                            color: AppColors.error,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Eliminar del equipo',
                            style: TextStyle(color: AppColors.error),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
