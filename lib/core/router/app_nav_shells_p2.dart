part of 'app_nav_shells.dart';

class InstagramNavBar extends ConsumerWidget {
  const InstagramNavBar({
    super.key,
    required this.selectedIndex,
    required this.onDestinationSelected,
    required this.activeIcons,
    required this.inactiveIcons,
    required this.labels,
  });

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<IconData> activeIcons;
  final List<IconData> inactiveIcons;
  final List<String> labels;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final unreadCount = ref.watch(unreadNotificationsCountProvider);

    return Container(
      decoration: BoxDecoration(
        color: context.cardBg,
        border: Border(top: BorderSide(color: context.divider, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 58,
          child: Row(
            children: List.generate(activeIcons.length, (i) {
              final isSelected = i == selectedIndex;
              final isNotificationTab = i == 3;

              Widget iconWidget = Icon(
                isSelected ? activeIcons[i] : inactiveIcons[i],
                size: 24,
                color: isSelected ? context.primaryColor : context.textMuted,
              );

              if (isNotificationTab && unreadCount > 0) {
                iconWidget = Badge(
                  backgroundColor: AppColors.error,
                  textColor: Colors.white,
                  smallSize: 8,
                  label: unreadCount > 99
                      ? const Text(
                          '99+',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : Text(
                          '$unreadCount',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                  child: iconWidget,
                );
              }

              return Expanded(
                child: InkWell(
                  onTap: () => onDestinationSelected(i),
                  splashColor: Colors.transparent,
                  highlightColor: Colors.transparent,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected && !context.isDarkMode
                              ? context.selectedSurface
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: iconWidget,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        labels[i],
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: isSelected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: isSelected
                              ? context.primaryColor
                              : context.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}