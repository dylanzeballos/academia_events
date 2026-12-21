// lib/features/organization/widgets/vip_monthly_report_sheet.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../providers/attendance_provider.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../utils/vip_attendance_exporter.dart';

/// Abre el modal de reportes desde la configuración del Pase VIP.
Future<void> showVipMonthlyReportSheet(
  BuildContext context, {
  required String organizationId,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _VipMonthlyReportSheet(organizationId: organizationId),
  );
}

class _VipMonthlyReportSheet extends ConsumerStatefulWidget {
  const _VipMonthlyReportSheet({required this.organizationId});

  final String organizationId;

  @override
  ConsumerState<_VipMonthlyReportSheet> createState() =>
      _VipMonthlyReportSheetState();
}

class _VipMonthlyReportSheetState
    extends ConsumerState<_VipMonthlyReportSheet> {
  bool _exporting = false;

  Future<void> _export() async {
    final now = DateTime.now();
    final month = await showMonthYearPicker(
      context,
      initialDate: DateTime(now.year, now.month, 1),
    );
    if (month == null || !mounted) return;

    setState(() => _exporting = true);
    try {
      final data = await ref
          .read(attendanceRepositoryProvider)
          .fetchOrgVipAttendance(widget.organizationId, month);
      await VipAttendanceExporter.export(data);
      if (mounted) AppFeedback.success(context, 'Informe VIP exportado.');
    } catch (_) {
      if (mounted) {
        AppFeedback.error(
          context,
          'No se pudo generar el informe VIP. Intenta de nuevo.',
        );
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(24, 18, 24, 24),
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Reportes',
                    style: TextStyle(
                      color: context.textOnBg,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Cerrar',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: context.textOnBg),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                border: Border.all(color: context.divider),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.summarize_outlined,
                        color: AppColors.primary,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Informe VIP mensual',
                          style: TextStyle(
                            color: context.textOnBg,
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Exporta a Excel las asistencias de los estudiantes VIP '
                    'del mes que elijas.',
                    style: TextStyle(
                      color: context.textMuted,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: AppColors.onPrimary,
                      minimumSize: const Size.fromHeight(AppSizes.buttonHeight),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(
                          AppSizes.radiusMedium,
                        ),
                      ),
                    ),
                    onPressed: _exporting ? null : _export,
                    icon: _exporting
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppColors.onPrimary,
                            ),
                          )
                        : const Icon(Icons.download_rounded, size: 18),
                    label: Text(
                      _exporting ? 'Generando Excel...' : 'Exportar a Excel',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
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
          child: const Text('Generar Excel'),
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
