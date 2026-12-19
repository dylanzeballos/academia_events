part of 'academy_classes_view.dart';

/// Horario semanal del panel de la academia.
///
/// Usa la misma grilla que el público ([ScheduleGridBody]) más el filtro por
/// ritmo, el resumen publicado/borrador y la acción de crear clase.
class AcademyClassesView extends ConsumerStatefulWidget {
  const AcademyClassesView({super.key});

  @override
  ConsumerState<AcademyClassesView> createState() => _AcademyClassesViewState();
}
