part of 'schedule_grid_body.dart';

/// Cuerpo de una grilla semanal: columna de horas + días con scroll
/// sincronizado. No trae header ni filtros; ocupa el alto disponible, así que
/// va dentro de un `Expanded` o como `body`.
class ScheduleGridBody extends StatefulWidget {
  const ScheduleGridBody({
    super.key,
    required this.entries,
    required this.onOpenClass,
    this.onAddClass,
    this.accessFor,
    this.showOrganization = false,
    this.genreColorMap = const {},
  });

  final List<OrgScheduleEntry> entries;
  final void Function(String classId) onOpenClass;
  final VoidCallback? onAddClass;

  /// Tipo de acceso del estudiante por clase (solo en "Mis clases").
  final ClassAccess? Function(String classId)? accessFor;

  /// Muestra logo + nombre de la academia en cada tarjeta.
  final bool showOrganization;

  final Map<String, Color> genreColorMap;

  @override
  State<ScheduleGridBody> createState() => _ScheduleGridBodyState();
}
