part of 'explore_classes_view.dart';

/// Explorar clases: eliges una academia y ves su horario semanal completo.
///
/// Antes se listaban las clases una debajo de otra; ahora el horario es la
/// superficie principal, con el selector de academias arriba.
class ExploreClassesView extends ConsumerStatefulWidget {
  const ExploreClassesView({super.key});

  @override
  ConsumerState<ExploreClassesView> createState() => _ExploreClassesViewState();
}

class _ExploreClassesViewState extends ConsumerState<ExploreClassesView> {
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
    final orgsAsync = ref.watch(organizationsWithPublishedClassesProvider);
    final selectedOrgId = ref.watch(selectedExploreOrgIdProvider);
    final selectedOrg = orgsAsync.value
        ?.where((o) => o.id == selectedOrgId)
        .firstOrNull;

    final vipAsync = selectedOrgId == null
        ? null
        : ref.watch(vipPlanProvider(selectedOrgId));
    final hasVipPlan = vipAsync?.value != null;
    final isLandscape =
        MediaQuery.of(context).orientation == Orientation.landscape;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Explorar clases',
              style: TextStyle(
                color: context.textOnBg,
                fontWeight: FontWeight.w700,
                fontSize: 18,
              ),
            ),
            if (selectedOrg != null)
              Text(
                selectedOrg.name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 11, color: context.textMuted),
              ),
          ],
        ),
        actions: [
          if (selectedOrgId != null && hasVipPlan)
            IconButton(
              tooltip: 'Pase VIP de la academia',
              icon: const Icon(Icons.stars_rounded, color: AppColors.warning),
              onPressed: () => _showVipPlan(selectedOrgId),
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
              ref.invalidate(organizationsWithPublishedClassesProvider);
              if (selectedOrgId != null) {
                ref.invalidate(orgScheduleEntriesProvider(selectedOrgId));
              }
            },
          ),
        ],
      ),
      body: orgsAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => AppErrorState(
          message: friendlyError(e),
          onRetry: () =>
              ref.invalidate(organizationsWithPublishedClassesProvider),
        ),
        data: (orgs) {
          if (orgs.isEmpty) return const _NoOrganizations();

          final selectedOrganization = orgs
              .where((organization) => organization.id == selectedOrgId)
              .firstOrNull;
          if (selectedOrganization == null) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!mounted) return;
              final currentOrgs = ref
                  .read(organizationsWithPublishedClassesProvider)
                  .value;
              if (currentOrgs == null || currentOrgs.isEmpty) return;
              final currentId = ref.read(selectedExploreOrgIdProvider);
              if (currentOrgs.any(
                (organization) => organization.id == currentId,
              )) {
                return;
              }
              ref
                  .read(selectedExploreOrgIdProvider.notifier)
                  .select(currentOrgs.first.id);
            });
          }

          return SafeArea(
            top: false,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _OrganizationSelector(
                  organizations: orgs,
                  selectedId: selectedOrgId,
                ),
                const Divider(height: 1),
                Expanded(
                  child: selectedOrganization == null
                      ? const _PickOrganization()
                      : WeeklyScheduleGrid(
                          key: ValueKey(selectedOrgId),
                          organizationId: selectedOrganization.id,
                          showAgendaView: true,
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _showVipPlan(String organizationId) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: context.cardBg,
      builder: (_) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        child: _VipPlanCard(organizationId: organizationId),
      ),
    );
  }
}

/// Selector horizontal de academias: logo real (o ícono, nunca iniciales) y
/// cantidad de clases publicadas.
class _OrganizationSelector extends ConsumerWidget {
  const _OrganizationSelector({
    required this.organizations,
    required this.selectedId,
  });

  final List<OrganizationWithClasses> organizations;
  final String? selectedId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 68,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: organizations.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final org = organizations[index];
          final isSelected = org.id == selectedId;
          return _OrganizationChip(
            organization: org,
            isSelected: isSelected,
            onTap: () =>
                ref.read(selectedExploreOrgIdProvider.notifier).select(org.id),
          );
        },
      ),
    );
  }
}

class _OrganizationChip extends StatelessWidget {
  const _OrganizationChip({
    required this.organization,
    required this.isSelected,
    required this.onTap,
  });

  final OrganizationWithClasses organization;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final classCount = organization.publishedClassCount;

    return Semantics(
      button: true,
      selected: isSelected,
      label:
          '${organization.name}, ${classCount == 1 ? '1 clase' : '$classCount clases'}',
      child: Material(
        color: isSelected
            ? AppColors.primary.withValues(alpha: 0.12)
            : context.cardBg,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected ? AppColors.primary : context.divider,
                width: isSelected ? 1.5 : 1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _OrganizationAvatar(organization: organization),
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 130),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        organization.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.textOnBg,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        classCount == 1 ? '1 clase' : '$classCount clases',
                        style: TextStyle(
                          color: context.textMuted,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected) ...[
                  const SizedBox(width: 6),
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 15,
                    color: AppColors.primary,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
