// lib/features/academy/views/academy_dashboard_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/repositories/organization_repository.dart';
import '../../../providers/dance_class_provider.dart';
import '../../../providers/membership_provider.dart';
import '../../../providers/organization_provider.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_feedback.dart';

import 'dashboard/dashboard_empty_orgs.dart';
import 'dashboard/dashboard_org_selector.dart';
import 'dashboard/dashboard_quick_actions.dart';
import 'dashboard/dashboard_stats_grid.dart';
import 'dashboard/upcoming_sessions_list.dart';

class AcademyDashboardView extends ConsumerStatefulWidget {
  const AcademyDashboardView({super.key});

  @override
  ConsumerState<AcademyDashboardView> createState() =>
      _AcademyDashboardViewState();
}

class _AcademyDashboardViewState extends ConsumerState<AcademyDashboardView> {
  @override
  Widget build(BuildContext context) {
    final selectedOrgId = ref.watch(selectedOrganizationIdProvider);
    final orgsAsync = ref.watch(myOrganizationsProvider);

    // Garantiza una academia seleccionada (o válida) sin depender de que el
    // provider de academias vuelva a emitir.
    final orgs = orgsAsync.value;
    if (orgs != null && orgs.isNotEmpty) {
      final isValid = orgs.any((o) => o.organization.id == selectedOrgId);
      if (!isValid) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final list = ref.read(myOrganizationsProvider).value;
          if (list == null || list.isEmpty) return;
          final current = ref.read(selectedOrganizationIdProvider);
          if (list.any((o) => o.organization.id == current)) return;
          ref
              .read(selectedOrganizationIdProvider.notifier)
              .select(list.first.organization.id);
        });
      }
    }

    if (selectedOrgId == null) {
      return orgsAsync.when(
        loading: () => Scaffold(
          backgroundColor: context.scaffoldBg,
          body: const Center(
            child: CircularProgressIndicator(color: AppColors.primary),
          ),
        ),
        error: (e, _) => Scaffold(
          backgroundColor: context.scaffoldBg,
          body: AppErrorState(message: friendlyError(e)),
        ),
        data: (orgs) {
          if (orgs.isEmpty) {
            return const Scaffold(body: Center(child: DashboardEmptyOrgs()));
          }
          return Scaffold(
            backgroundColor: context.scaffoldBg,
            body: const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),
          );
        },
      );
    }

    final statsAsync = ref.watch(orgStatsProvider);
    final membershipAsync = ref.watch(
      organizationMembershipProvider(selectedOrgId),
    );
    final myRole = ref.watch(myOrgRoleProvider);
    final canManageTeam = myRole?.canManageMembers ?? false;
    final canManageContent =
        (myRole?.canManageClasses ?? false) ||
        (myRole?.canManageEvents ?? false);
    final canCheckIn = myRole?.canTakeAttendance ?? false;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        title: Text(
          'Panel',
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: orgsAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => AppErrorState(message: friendlyError(e)),
        data: (orgs) {
          if (orgs.isEmpty) return const DashboardEmptyOrgs();

          OrganizationWithRole? currentOrgWithRole;
          for (final o in orgs) {
            if (o.organization.id == selectedOrgId) {
              currentOrgWithRole = o;
              break;
            }
          }
          currentOrgWithRole ??= orgs.first;

          return RefreshIndicator(
            color: AppColors.primary,
            onRefresh: () async {
              ref.invalidate(orgStatsProvider);
              ref.invalidate(organizationMembershipProvider(selectedOrgId));
              ref.invalidate(orgClassesProvider);
              ref.invalidate(orgWeeklyScheduleEntriesProvider);
              ref.invalidate(nextOrgSessionProvider);
              ref.invalidate(organizationViewsStatsProvider(selectedOrgId));
            },
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. Selector de Academia
                  DashboardOrgSelector(
                    orgs: orgs,
                    selectedOrgId: selectedOrgId,
                    currentRole: currentOrgWithRole.role,
                    onSelected: (orgId) {
                      ref
                          .read(selectedOrganizationIdProvider.notifier)
                          .select(orgId);
                    },
                  ),
                  const SizedBox(height: 14),

                  // 2. Banner del Día
                  _TodayBanner(
                    statsAsync: statsAsync,
                    membershipAsync: membershipAsync,
                  ),
                  const SizedBox(height: 18),

                  // 3. Acciones Rápidas
                  DashboardQuickActions(
                    canManageContent: canManageContent,
                    canManageTeam: canManageTeam,
                    canCheckIn: canCheckIn,
                  ),
                  const SizedBox(height: 20),

                  // 4. Estadísticas (Grid)
                  statsAsync.when(
                    loading: () => const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.primary,
                      ),
                    ),
                    error: (e, _) => Text(
                      friendlyError(e),
                      style: TextStyle(color: context.textMuted),
                    ),
                    data: (stats) => DashboardStatsGrid(
                      stats: stats,
                      organization: currentOrgWithRole!.organization,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 5. Sesiones programadas
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Sesiones programadas',
                        style: TextStyle(
                          color: context.textOnBg,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.go(AppRoutes.academyClasses),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          minimumSize: const Size(44, 44),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                        ),
                        child: const Text(
                          'Ver horario',
                          style: TextStyle(fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  const UpcomingSessionsList(),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Banner Operativo del Día
// ─────────────────────────────────────────────
class _TodayBanner extends StatelessWidget {
  const _TodayBanner({required this.statsAsync, required this.membershipAsync});

  final AsyncValue<Map<String, dynamic>> statsAsync;
  final AsyncValue<bool> membershipAsync;

  @override
  Widget build(BuildContext context) {
    final todaySessions = statsAsync.maybeWhen(
      data: (s) => s['todaySessions'] ?? 0,
      orElse: () => 0,
    );
    final sessionsLabel = todaySessions == 1
        ? 'Hoy tienes 1 clase programada'
        : 'Hoy tienes $todaySessions clases programadas';
    final membershipIsActive = membershipAsync.value;
    final membershipLabel = membershipAsync.when(
      data: (isActive) =>
          isActive ? 'Membresía activa' : 'Sin membresía activa',
      loading: () => 'Consultando membresía…',
      error: (_, _) => 'Estado de membresía no disponible',
    );
    final statusColor = membershipIsActive == false
        ? context.divider
        : AppColors.primary;
    final statusIconColor = membershipIsActive == false
        ? context.textMuted
        : Theme.of(context).colorScheme.onPrimary;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: statusColor,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              membershipIsActive == false
                  ? Icons.flash_off_rounded
                  : Icons.flash_on_rounded,
              color: statusIconColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  membershipLabel,
                  style: TextStyle(
                    color: context.textOnBg,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$sessionsLabel • Check-in QR activo',
                  style: TextStyle(color: context.textMuted, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Banner Operativo del Día
// ─────────────────────────────────────────────
