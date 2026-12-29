part of 'my_classes_view.dart';

/// "Mis clases" como horario semanal: solo las clases con un pase activo, con
/// una marca del tipo de acceso (VIP, mensual o pase de N sesiones) en cada
/// clase. Las clases anotadas sin pase o sin sesiones quedan en una sección
/// aparte para comprarlas o quitarlas del horario.
///
/// Al tocar una clase se abre el modal de acceso con el QR de la próxima
/// sesión (las entradas de clases ya no viven en la pestaña de tickets).
class MyClassesView extends ConsumerStatefulWidget {
  const MyClassesView({super.key});

  @override
  ConsumerState<MyClassesView> createState() => _MyClassesViewState();
}

class _MyClassesViewState extends ConsumerState<MyClassesView> {
  DateTime _selectedDay = DateTime.now();
  StudentScheduleMode _mode = StudentScheduleMode.week;

  void _selectDay(DateTime day) {
    setState(() => _selectedDay = DateTime(day.year, day.month, day.day));
  }

  void _changeWeek(int offset) {
    setState(() => _selectedDay = _selectedDay.add(Duration(days: 7 * offset)));
  }

  Future<void> _toggleOrientation(bool isLandscape) async {
    if (isLandscape) {
      await ScreenOrientation.lockPortrait();
    } else {
      await ScreenOrientation.lockLandscape();
    }
  }

  @override
  void dispose() {
    // La orientación es estado global: restaurarla evita que otra pantalla
    // herede el horizontal.
    ScreenOrientation.lockPortrait();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final overviewAsync = ref.watch(myClassesOverviewProvider);
    final overview = overviewAsync.value;
    final pending = overview?.pending ?? const <PendingMyClass>[];
    final activeVips =
        (ref.watch(myVipMembershipsProvider).value ??
                const <VipMembershipModel>[])
            .where((v) => v.isActive)
            .toList();
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        title: Text(
          'Mis clases',
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.w700,
            fontSize: 18,
          ),
        ),
        actions: [
          if (pending.isNotEmpty)
            IconButton(
              tooltip: pending.length == 1
                  ? '1 clase fuera de tu horario'
                  : '${pending.length} clases fuera de tu horario',
              icon: Badge(
                label: Text('${pending.length}'),
                backgroundColor: AppColors.warning,
                textColor: AppColors.lightText,
                child: const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.warning,
                ),
              ),
              onPressed: () => _showPendingSheet(context, pending),
            ),
          IconButton(
            tooltip: 'Explorar clases',
            icon: Icon(Icons.explore_outlined, color: context.textMuted),
            onPressed: () => _openExplore(context),
          ),
          IconButton(
            tooltip: isLandscape ? 'Volver a vertical' : 'Ver en horizontal',
            icon: Icon(
              isLandscape
                  ? Icons.screen_lock_portrait_rounded
                  : Icons.screen_rotation_rounded,
              color: AppColors.primary,
            ),
            onPressed: () => _toggleOrientation(isLandscape),
          ),
          IconButton(
            tooltip: 'Actualizar',
            icon: Icon(Icons.refresh_rounded, color: context.textMuted),
            onPressed: () {
              ref.invalidate(myEnrollmentsProvider);
              ref.invalidate(myClassPassesProvider);
              ref.invalidate(myVipMembershipsProvider);
              ref.invalidate(myClassesOverviewProvider);
            },
          ),
        ],
      ),
      body: overviewAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => AppErrorState(
          message: friendlyError(e),
          onRetry: () => ref.invalidate(myClassesOverviewProvider),
        ),
        data: (overview) {
          if (overview.isEmpty) {
            return _EmptyState(onExplore: () => _openExplore(context));
          }

          return SafeArea(
            top: false,
            child: Column(
              children: [
                // En horizontal el horario necesita todo el alto posible.
                if (activeVips.isNotEmpty && !isLandscape)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                    child: _VipCounters(memberships: activeVips),
                  ),
                if (overview.entries.isNotEmpty)
                  StudentClassScheduleControls(
                    selectedDay: _selectedDay,
                    mode: _mode,
                    onDaySelected: _selectDay,
                    onModeChanged: (mode) => setState(() => _mode = mode),
                    onWeekChanged: _changeWeek,
                  ),
                if (overview.entries.isNotEmpty)
                  Expanded(
                    child: _mode == StudentScheduleMode.agenda
                        ? StudentClassAgenda(
                            day: _selectedDay,
                            entries: overview.entries,
                            showOrganization: true,
                            accessFor: (classId) =>
                                overview.accessByClass[classId],
                            onOpenClass: (classId) =>
                                _openClass(context, overview, classId),
                          )
                        : ScheduleGridBody(
                            entries: overview.entries,
                            showOrganization: true,
                            accessFor: (classId) =>
                                overview.accessByClass[classId],
                            onOpenClass: (classId) =>
                                _openClass(context, overview, classId),
                          ),
                  )
                else
                  const Expanded(child: _PendingOnlyState()),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showPendingSheet(
    BuildContext context,
    List<PendingMyClass> items,
  ) async {
    final result =
        await showModalBottomSheet<
          ({_PendingAction action, PendingMyClass item})
        >(
          context: context,
          backgroundColor: context.cardBg,
          isScrollControlled: true,
          showDragHandle: true,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(
              top: Radius.circular(AppSizes.radiusLarge),
            ),
          ),
          builder: (_) => _PendingSheet(items: items),
        );
    if (!context.mounted || result == null) return;

    switch (result.action) {
      case _PendingAction.buy:
        await _openPurchase(context, ref, result.item);
      case _PendingAction.remove:
        await _remove(context, ref, result.item);
    }
  }

  void _openClass(
    BuildContext context,
    MyClassesOverview overview,
    String classId,
  ) {
    final enrollmentId = overview.enrollmentByClass[classId];
    final danceClass = overview.entries
        .where((entry) => entry.danceClass.id == classId)
        .firstOrNull
        ?.danceClass;
    if (enrollmentId == null || danceClass == null) return;

    ClassAccessSheet.show(
      context,
      danceClass: danceClass,
      access:
          overview.accessByClass[classId] ??
          const ClassAccess(kind: ClassAccessKind.none),
      enrollmentId: enrollmentId,
    );
  }

  void _openExplore(BuildContext context) {
    Navigator.of(context)
        .push(MaterialPageRoute(builder: (_) => const ExploreClassesView()));
  }

  Future<void> _openPurchase(
    BuildContext context,
    WidgetRef ref,
    PendingMyClass item,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.cardBg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusLarge),
        ),
      ),
      builder: (_) => ClassPassPurchaseSheet(enrollment: item.enrollment),
    );
    _refresh(ref);
  }

  Future<void> _remove(
    BuildContext context,
    WidgetRef ref,
    PendingMyClass item,
  ) async {
    final confirmed = await showAppConfirm(
      context,
      title: 'Quitar de mi horario',
      message:
          '¿Quitar "${item.danceClass.title}" de tu horario? '
          'Puedes volver a anotarte cuando quieras.',
      confirmLabel: 'Quitar',
      isDangerous: true,
    );
    if (!confirmed || !context.mounted) return;

    final success = await ref
        .read(enrollmentActionProvider.notifier)
        .cancel(item.enrollment.id);
    if (!context.mounted) return;

    _refresh(ref);
    if (success) {
      AppFeedback.success(context, 'Clase quitada de tu horario.');
    } else {
      AppFeedback.error(
        context,
        ref.read(enrollmentActionProvider).error ??
            'No se pudo quitar la clase.',
      );
    }
  }

  void _refresh(WidgetRef ref) {
    ref.invalidate(myEnrollmentsProvider);
    ref.invalidate(myClassPassesProvider);
    ref.invalidate(myClassesOverviewProvider);
  }
}

/// Acción elegida en el modal de clases pendientes.
enum _PendingAction { buy, remove }
