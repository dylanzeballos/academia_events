part of 'profile_view.dart';

extension _ProfileViewSheets on _ProfileViewState {
  Future<void> _openThemeSheet(BuildContext context, WidgetRef ref) async {
    final selected = await showModalBottomSheet<ThemeMode>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.cardBg,
      builder: (_) => _ThemeSheet(current: ref.read(themeModeProvider)),
    );
    if (selected == null) return;
    ref.read(themeModeProvider.notifier).set(selected);
  }

  Widget _buildModeTile(BuildContext context, WidgetRef ref, bool isAcademy) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(Icons.swap_horiz_rounded, color: AppColors.primary),
      title: Text(
        'Modo de la app',
        style: TextStyle(color: context.textOnBg, fontSize: 14),
      ),
      subtitle: Text(
        isAcademy ? 'Estás en modo academia' : 'Estás en modo estudiante',
        style: TextStyle(color: context.textMuted, fontSize: 12),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Cambiar',
            style: TextStyle(
              color: AppColors.primary,
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(width: 2),
          Icon(Icons.chevron_right_rounded, size: 20, color: context.textMuted),
        ],
      ),
      onTap: () => _openModeSheet(context, ref),
    );
  }

  Future<void> _openModeSheet(BuildContext context, WidgetRef ref) async {
    final selected = await showModalBottomSheet<AppLayoutMode>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.cardBg,
      builder: (_) =>
          _ModeSheet(current: ref.read(effectiveLayoutModeProvider)),
    );
    if (selected == null || !context.mounted) return;
    _onModeChanged(context, ref, selected);
  }
}
