import 'package:flutter/material.dart';

import '../../../../core/utils/theme_extensions.dart';
import 'timeline_scale.dart';

class TimelineLabels extends StatelessWidget {
  const TimelineLabels({
    super.key,
    required this.scale,
    this.zoom = 1,
    this.hourStep = 1,
  });

  final TimelineScale scale;
  final double zoom;

  /// Fuerza un salto fijo entre etiquetas (p. ej. cada 3 h en el calendario
  /// vacío). Con 1 se calcula automáticamente según la altura disponible.
  final int hourStep;
  static const double _minLabelGap = 14;

  @override
  Widget build(BuildContext context) {
    if (scale.totalHours <= 0) return const SizedBox.shrink();

    final children = <Widget>[];
    final totalHours = scale.totalHours;
    for (var i = 0; i <= totalHours; i++) {
      final hour = scale.startHour + i;
      final isBoundary = i == 0 || i == totalHours;
      if (scale.collapseInactiveHours &&
          !isBoundary &&
          !scale.isActiveHour(hour)) {
        continue;
      }
      final segPx = i < totalHours
          ? scale.pxPerHourAt(hour)
          : scale.pxPerHourAt(hour - 1);
      final step = hourStep > 1
          ? hourStep
          : segPx >= _minLabelGap
          ? 1
          : (segPx >= _minLabelGap / 2 ? 2 : 3);
      if (!isBoundary && i % step != 0) continue;

      final top = scale.topAt(hour);
      // La etiqueta de las 00:00 se dibuja dentro del área visible; la de las
      // 24:00 queda apoyada sobre el borde inferior.
      final y = i == 0
          ? top
          : isBoundary
          ? top - 11
          : top + 1;
      children.add(
        Positioned(
          top: y,
          left: 0,
          right: 4,
          child: Text(
            '${hour.toString().padLeft(2, '0')}:00',
            textAlign: TextAlign.right,
            style: TextStyle(color: context.textMuted, fontSize: 10 * zoom),
          ),
        ),
      );
    }

    return SizedBox(
      height: scale.totalHeight,
      child: Stack(children: children),
    );
  }
}
