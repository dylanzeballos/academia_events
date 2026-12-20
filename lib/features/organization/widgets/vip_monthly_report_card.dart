import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../providers/attendance_provider.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/app_section_card.dart';
import '../utils/vip_attendance_exporter.dart';

/// Descarga del informe VIP mensual.
///
/// Se muestra en la pestaña Info del panel de la academia, fuera de la
/// configuración del Pase VIP.
class VipMonthlyReportCard extends ConsumerWidget {
  const VipMonthlyReportCard({super.key, required this.organizationId});

  final String organizationId;

  Future<void> _export(BuildContext context, WidgetRef ref) async {
    final now = DateTime.now();
    final month = await showMonthYearPicker(
      context,
      initialDate: DateTime(now.year, now.month, 1),
    );
    if (month == null || !context.mounted) return;

    try {
      final data = await ref
          .read(attendanceRepositoryProvider)
          .fetchOrgVipAttendance(organizationId, month);
      await VipAttendanceExporter.export(data);
    } catch (_) {
      if (context.mounted) {
        AppFeedback.error(
          context,
          'No se pudo generar el informe VIP. Intenta de nuevo.',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return AppSectionCard(
      title: 'Informe VIP mensual',
      icon: Icons.summarize_outlined,
      children: [
        Text(
          'Descarga un Excel con las asistencias de los estudiantes VIP. '
          'Elegí el mes y el año.',
          style: TextStyle(
            color: context.textMuted,
            fontSize: 12.5,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          icon: const Icon(Icons.download_rounded, size: 18),
          label: const Text('Descargar informe'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.primary,
            side: BorderSide(color: AppColors.primary.withValues(alpha: 0.5)),
            minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
          ),
          onPressed: () => _export(context, ref),
        ),
      ],
    );
  }
}

const _monthNames = [
  'Enero',
  'Febrero',
  'Marzo',
  'Abril',
  'Mayo',
  'Junio',
  'Julio',
  'Agosto',
  'Septiembre',
  'Octubre',
  'Noviembre',
  'Diciembre',
];

/// Selector exclusivo de mes y año para el informe VIP mensual.
Future<DateTime?> showMonthYearPicker(
  BuildContext context, {
  required DateTime initialDate,
}) {
  return showDialog<DateTime>(
    context: context,
    builder: (_) => _MonthYearPickerDialog(initialDate: initialDate),
  );
}

class _MonthYearPickerDialog extends StatefulWidget {
  const _MonthYearPickerDialog({required this.initialDate});

  final DateTime initialDate;

  @override
  State<_MonthYearPickerDialog> createState() => _MonthYearPickerDialogState();
}

class _MonthYearPickerDialogState extends State<_MonthYearPickerDialog> {
  late int _month;
  late int _year;

  @override
  void initState() {
    super.initState();
    _month = widget.initialDate.month;
    _year = widget.initialDate.year;
  }

  @override
  Widget build(BuildContext context) {
    final currentYear = DateTime.now().year;
    final years = [for (var y = currentYear + 1; y >= currentYear - 2; y--) y];

    return AlertDialog(
      backgroundColor: context.cardBg,
      title: Text(
        'Seleccionar mes y año',
        style: TextStyle(
          color: context.textOnBg,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      content: Row(
        children: [
          Expanded(
            flex: 3,
            child: _PickerField(
              label: 'Mes',
              child: DropdownButton<int>(
                value: _month,
                isExpanded: true,
                isDense: true,
                dropdownColor: context.cardBg,
                style: TextStyle(color: context.textOnBg, fontSize: 13),
                iconEnabledColor: context.textMuted,
                items: [
                  for (var i = 1; i <= 12; i++)
                    DropdownMenuItem(value: i, child: Text(_monthNames[i - 1])),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _month = value);
                },
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: _PickerField(
              label: 'Año',
              child: DropdownButton<int>(
                value: _year,
                isExpanded: true,
                isDense: true,
                dropdownColor: context.cardBg,
                style: TextStyle(color: context.textOnBg, fontSize: 13),
                iconEnabledColor: context.textMuted,
                items: [
                  for (final year in years)
                    DropdownMenuItem(value: year, child: Text('$year')),
                ],
                onChanged: (value) {
                  if (value != null) setState(() => _year = value);
                },
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancelar', style: TextStyle(color: context.textMuted)),
        ),
        FilledButton(
          onPressed: () =>
              Navigator.of(context).pop(DateTime(_year, _month, 1)),
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.onPrimary,
          ),
          child: const Text('Descargar'),
        ),
      ],
    );
  }
}

class _PickerField extends StatelessWidget {
  const _PickerField({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return InputDecorator(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: context.textMuted, fontSize: 12),
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          borderSide: BorderSide(color: context.divider),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          borderSide: BorderSide(color: context.divider),
        ),
      ),
      child: child,
    );
  }
}
