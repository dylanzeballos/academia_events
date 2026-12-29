import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/class_presentation.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/class_access.dart';
import '../../../providers/dance_class_provider.dart';
import 'schedule_class_card.dart';

/// Celda de una grilla semanal: un día × una hora.
///
/// Si hay varias clases a la misma hora se apilan todas como tarjetas
/// completas. El alto de la fila lo calcula [ScheduleGridBody] a partir de la
/// celda más cargada, así que ninguna queda en formato compacto ni se recorta.
class ScheduleDayColumn extends StatelessWidget {
  const ScheduleDayColumn({
    super.key,
    required this.dayOfWeek,
    required this.hour,
    required this.entries,
    required this.width,
    required this.genreColorMap,
    required this.onOpenClass,
    this.onAddClass,
    this.accessFor,
    this.showOrganization = false,
  });

  final int dayOfWeek;
  final int hour;
  final List<OrgScheduleEntry> entries;
  final double width;
  final Map<String, Color> genreColorMap;
  final void Function(String classId) onOpenClass;
  final VoidCallback? onAddClass;

  /// Tipo de acceso del estudiante por clase (solo en "Mis clases").
  final ClassAccess? Function(String classId)? accessFor;

  /// Muestra logo + nombre de la academia en cada tarjeta.
  final bool showOrganization;

  /// Alto de una tarjeta completa. Lo usa [ScheduleGridBody] para calcular el
  /// alto de la fila de cada hora.
  static const double cardHeight = 86;

  /// Relleno de la celda y separación entre tarjetas apiladas (públicos para
  /// que [ScheduleGridBody] use los mismos valores).
  static const double cellPadding = 6;
  static const double cardGap = 8;

  /// Grosor de la línea inferior que separa un horario del siguiente.
  static const double rowBorder = 2;

  int _parseHour(String timeStr) {
    try {
      final clean = timeStr.trim().split(' ')[0].split('+')[0];
      return int.parse(clean.split(':')[0]);
    } catch (_) {
      return 12;
    }
  }

  Color _colorFor(String genre) => genreColorMap[genre] ?? genreColor(genre);

  @override
  Widget build(BuildContext context) {
    final matches =
        entries
            .where(
              (e) =>
                  e.schedule.dayOfWeek == dayOfWeek &&
                  _parseHour(e.schedule.startTime) == hour,
            )
            .toList()
          ..sort(
            (a, b) => a.schedule.startTime.compareTo(b.schedule.startTime),
          );

    // Líneas de la grilla marcadas en todas las vistas (públicas y de la
    // academia) para que se distinga cada celda.
    final lineColor = AppColors.primary.withValues(alpha: 0.45);

    final border = Border(
      right: BorderSide(color: lineColor, width: 1.5),
      // Línea que separa un horario de otro.
      bottom: BorderSide(color: lineColor, width: rowBorder),
    );

    if (matches.isEmpty) {
      return SizedBox(
        width: width,
        child: DecoratedBox(
          decoration: BoxDecoration(border: border),
          child: onAddClass == null
              ? const SizedBox.expand()
              : Semantics(
                  button: true,
                  label:
                      'Agregar clase el ${weekdayName(dayOfWeek)} a las ${hourLabel(hour)}',
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: onAddClass,
                      child: Center(
                        child: Icon(
                          Icons.add_rounded,
                          size: 16,
                          color: context.textMuted.withValues(alpha: 0.35),
                        ),
                      ),
                    ),
                  ),
                ),
        ),
      );
    }

    if (matches.length == 1) {
      final entry = matches.first;
      final genre = classGenre(entry.danceClass.title);
      return Container(
        width: width,
        decoration: BoxDecoration(border: border),
        padding: const EdgeInsets.all(cellPadding),
        child: Align(
          alignment: Alignment.topCenter,
          // Alto fijo: si la fila creció por otra clase del día, la tarjeta
          // mantiene el tamaño por defecto en vez de estirarse.
          child: SizedBox(
            height: cardHeight,
            width: double.infinity,
            child: ScheduleClassCard(
              entry: entry,
              themeColor: _colorFor(genre),
              styleTag: genre,
              access: accessFor?.call(entry.danceClass.id),
              showOrganization: showOrganization,
              onTap: () => onOpenClass(entry.danceClass.id),
            ),
          ),
        ),
      );
    }

    return Container(
      width: width,
      decoration: BoxDecoration(border: border),
      padding: const EdgeInsets.all(cellPadding),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < matches.length; i++) ...[
            if (i > 0) const SizedBox(height: cardGap),
            Expanded(
              child: ScheduleClassCard(
                entry: matches[i],
                themeColor: _colorFor(classGenre(matches[i].danceClass.title)),
                styleTag: classGenre(matches[i].danceClass.title),
                access: accessFor?.call(matches[i].danceClass.id),
                showOrganization: showOrganization,
                onTap: () => onOpenClass(matches[i].danceClass.id),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
