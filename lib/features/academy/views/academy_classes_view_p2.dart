part of 'academy_classes_view.dart';

class _AcademyClassesViewState extends ConsumerState<AcademyClassesView> {
  /// Ritmo seleccionado para filtrar; `null` = todos.
  String? _selectedGenre;

  /// Deja la pantalla en vertical y espera al frame siguiente antes de navegar:
  /// así la pantalla destino no se abre rotada.
  Future<void> _resetToPortrait() async {
    await ScreenOrientation.lockPortrait();
    await WidgetsBinding.instance.endOfFrame;
  }

  Future<void> _toggleOrientation(bool isLandscape) async {
    if (isLandscape) {
      await ScreenOrientation.lockPortrait();
    } else {
      await ScreenOrientation.lockLandscape();
    }
  }

  Future<void> _backToDashboard() async {
    await _resetToPortrait();
    if (!mounted) return;
    context.go(AppRoutes.academyDashboard);
  }

  @override
  void dispose() {
    // La orientación es estado global: restaurarla evita que otra pantalla
    // herede el horizontal.
    ScreenOrientation.lockPortrait();
    super.dispose();
  }

  Future<void> _openCreateClass() async {
    await _resetToPortrait();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => const ClassCreateView()),
    );
    if (!mounted) return;
    ref.invalidate(orgClassesProvider);
    ref.invalidate(orgWeeklyScheduleEntriesProvider);
  }

  Future<void> _openClassDetail(String classId) async {
    await _resetToPortrait();
    if (!mounted) return;
    await context.push('${AppRoutes.classDetail}/$classId');
    if (!mounted) return;
    ref.invalidate(orgClassesProvider);
    ref.invalidate(orgWeeklyScheduleEntriesProvider);
  }

  /// Configuración del Pase VIP: antes vivía como pestaña en el detalle de la
  /// academia; ahora se abre desde el horario, donde se vende ese pase.
  Future<void> _openVipPlan() async {
    final orgId = ref.read(selectedOrganizationIdProvider);
    if (orgId == null) return;
    await _resetToPortrait();
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => _VipPlanPage(organizationId: orgId)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final entriesAsync = ref.watch(orgWeeklyScheduleEntriesProvider);
    final myRole = ref.watch(myOrgRoleProvider);
    final canManage = myRole?.canManageClasses ?? false;
    final isAdmin = ref.watch(isOrgAdminProvider);
    final legendEntries = entriesAsync.value ?? const <OrgScheduleEntry>[];
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return PopScope<void>(
      canPop: false,
      onPopInvokedWithResult: (_, _) async {
        await _backToDashboard();
      },
      child: Scaffold(
        backgroundColor: context.scaffoldBg,
        appBar: AppBar(
          backgroundColor: context.cardBg,
          elevation: 0,
          automaticallyImplyLeading: false,
          title: Text(
            'Horario semanal',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 18,
              color: context.textOnBg,
            ),
          ),
          actions: [
            if (isAdmin)
              IconButton(
                tooltip: 'Configurar Pase VIP',
                icon: const Icon(Icons.stars_rounded, color: AppColors.warning),
                onPressed: _openVipPlan,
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
              tooltip: 'Actualizar horario',
              icon: Icon(Icons.refresh_rounded, color: context.textMuted),
              onPressed: () {
                ref.invalidate(orgClassesProvider);
                ref.invalidate(orgWeeklyScheduleEntriesProvider);
              },
            ),
          ],
          bottom: legendEntries.isEmpty || isLandscape
              ? null
              : PreferredSize(
                  preferredSize: const Size.fromHeight(38),
                  child: _ScheduleLegend(entries: legendEntries),
                ),
        ),
        body: SafeArea(
          child: entriesAsync.when(
            loading: () => const LoadingIndicator(),
            error: (e, _) => AppErrorState(
              message: friendlyError(e),
              onRetry: () {
                ref.invalidate(orgClassesProvider);
                ref.invalidate(orgWeeklyScheduleEntriesProvider);
              },
            ),
            data: (allEntries) {
              if (allEntries.isEmpty) {
                return _buildEmptyState(context, canManage);
              }

              final genres =
                  allEntries
                      .map((e) => classGenre(e.danceClass.title))
                      .toSet()
                      .toList()
                    ..sort();

              int countFor(String genre) => allEntries
                  .where((e) => classGenre(e.danceClass.title) == genre)
                  .map((e) => e.danceClass.id)
                  .toSet()
                  .length;

              final entries = _selectedGenre == null
                  ? allEntries
                  : allEntries
                        .where(
                          (e) =>
                              classGenre(e.danceClass.title) == _selectedGenre,
                        )
                        .toList();

              final filterBar = GenreFilterBar(
                genres: genres,
                selected: _selectedGenre,
                onSelected: (genre) => setState(() => _selectedGenre = genre),
                countFor: countFor,
              );

              if (entries.isEmpty) {
                return Column(
                  children: [
                    filterBar,
                    Expanded(
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'No hay clases de este ritmo en el horario.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: context.textMuted),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              }

              return Column(
                children: [
                  filterBar,
                  Expanded(
                    child: ScheduleGridBody(
                      entries: entries,
                      onOpenClass: _openClassDetail,
                      onAddClass: canManage ? _openCreateClass : null,
                    ),
                  ),
                ],
              );
            },
          ),
        ),
        floatingActionButton: canManage
            ? FloatingActionButton.extended(
                tooltip: 'Crear una clase nueva',
                onPressed: _openCreateClass,
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.onPrimary,
                icon: const Icon(Icons.add_rounded, size: 20),
                label: const Text('Nueva clase'),
              )
            : null,
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, bool canManage) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSizes.paddingLarge),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.calendar_month_rounded,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Todavía no hay clases en el horario',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Text(
                canManage
                    ? 'Crea una clase y elige los días y horarios en los que se dicta. '
                          'Mientras esté en borrador solo la ves tú.'
                    : 'Pídele a un administrador de la academia que configure el horario.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.textMuted,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
            ),
            if (canManage) ...[
              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _openCreateClass,
                icon: const Icon(Icons.add_rounded, size: 18),
                label: const Text('Crear clase'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: AppColors.onPrimary,
                  minimumSize: const Size(0, AppSizes.buttonHeight),
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
