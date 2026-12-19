part of 'event_filters_bar.dart';

Future<void> showEventFiltersSheet(
  BuildContext context, {
  bool showOrganizationFilter = true,
}) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.cardBg,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppSizes.radiusLarge),
      ),
    ),
    builder: (sheetContext) {
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
              child: Row(
                children: [
                  Text(
                    'Filtros',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: context.textOnBg,
                    ),
                  ),
                  const Spacer(),
                  IconButton(
                    onPressed: () => Navigator.pop(sheetContext),
                    icon: Icon(Icons.close, color: context.textMuted),
                    tooltip: 'Cerrar',
                  ),
                ],
              ),
            ),
            EventFiltersBar(showOrganizationFilter: showOrganizationFilter),
            const SizedBox(height: 8),
          ],
        ),
      );
    },
  );
}

class _PillMenu<T> extends StatelessWidget {
  const _PillMenu({
    required this.child,
    required this.itemBuilder,
    required this.onSelected,
    required this.tooltip,
    this.enabled = true,
  });

  final Widget child;
  final PopupMenuItemBuilder<T> itemBuilder;
  final ValueChanged<T> onSelected;
  final String tooltip;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<T>(
      tooltip: tooltip,
      enabled: enabled,
      onSelected: onSelected,
      itemBuilder: itemBuilder,
      color: context.cardBg,
      position: PopupMenuPosition.under,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        side: BorderSide(color: context.divider),
      ),
      child: child,
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({
    required this.icon,
    required this.label,
    this.dense = false,
    this.active = false,
  });

  final IconData icon;
  final String label;
  final bool dense;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final fg = active ? AppColors.primary : context.textOnBg;
    final bg = active
        ? AppColors.primary.withValues(alpha: 0.14)
        : context.cardBg;
    final border = active ? AppColors.primary : context.divider;

    return Container(
      height: dense ? 30 : 36,
      padding: EdgeInsets.symmetric(horizontal: dense ? 10 : 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: dense ? 14 : 16, color: fg),
          SizedBox(width: dense ? 4 : 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 150),
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: dense ? 11 : 13,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                color: fg,
              ),
            ),
          ),
          SizedBox(width: dense ? 2 : 4),
          Icon(
            Icons.keyboard_arrow_down_rounded,
            size: dense ? 16 : 18,
            color: fg,
          ),
        ],
      ),
    );
  }
}
