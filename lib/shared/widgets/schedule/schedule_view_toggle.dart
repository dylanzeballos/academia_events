import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';

/// Botón compacto que alterna entre la vista de lista (agenda del día) y la
/// grilla semanal. Muestra el ícono del modo activo para no ocupar una fila
/// entera con dos etiquetas.
class ScheduleViewToggle extends StatelessWidget {
  const ScheduleViewToggle({
    super.key,
    required this.showingWeek,
    required this.onToggle,
  });

  final bool showingWeek;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: showingWeek ? 'Ver como lista' : 'Ver como grilla semanal',
      onPressed: onToggle,
      icon: Icon(
        showingWeek ? Icons.grid_view_rounded : Icons.view_list_rounded,
      ),
      color: showingWeek ? AppColors.primary : context.textMuted,
    );
  }
}
