part of 'membership_plan_dialog.dart';

class _PlanSwitch extends StatelessWidget {
  const _PlanSwitch({
    required this.label,
    required this.value,
    required this.onChanged,
    this.helper,
  });

  final String label;
  final String? helper;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return SwitchListTile.adaptive(
      contentPadding: EdgeInsets.zero,
      dense: true,
      title: Text(
        label,
        style: TextStyle(color: context.textOnBg, fontSize: 14),
      ),
      subtitle: helper == null
          ? null
          : Text(
              helper!,
              style: TextStyle(color: context.textMuted, fontSize: 11.5),
            ),
      value: value,
      onChanged: onChanged,
    );
  }
}
