part of 'class_access_sheet.dart';

/// Acceso a una clase desde "Mis clases": muestra el QR de la próxima sesión
/// (o el estado del Pase VIP/mensual) sin salir del horario.
class ClassAccessSheet extends ConsumerWidget {
  const ClassAccessSheet({
    super.key,
    required this.danceClass,
    required this.access,
    required this.enrollmentId,
  });

  final ClassModel danceClass;
  final ClassAccess access;
  final String enrollmentId;

  static Future<void> show(
    BuildContext context, {
    required ClassModel danceClass,
    required ClassAccess access,
    required String enrollmentId,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: context.cardBg,
      builder: (_) => ClassAccessSheet(
        danceClass: danceClass,
        access: access,
        enrollmentId: enrollmentId,
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ticketsAsync = ref.watch(myClassTicketsProvider);
    final vipMembership =
        (ref.watch(myVipMembershipsProvider).value ??
                const <VipMembershipModel>[])
            .where(
              (v) =>
                  v.isActive && v.organizationId == danceClass.organizationId,
            )
            .firstOrNull;

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.86,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _Header(danceClass: danceClass),
                  const SizedBox(height: 12),
                  _AccessBadge(access: access, vipMembership: vipMembership),
                  const SizedBox(height: 16),
                  ticketsAsync.when(
                    loading: () =>
                        const SizedBox(height: 180, child: LoadingIndicator()),
                    error: (e, _) => AppErrorState(
                      message: friendlyError(e),
                      onRetry: () => ref.invalidate(myClassTicketsProvider),
                    ),
                    data: (tickets) => _EntrySection(
                      tickets: _ticketsForClass(tickets),
                      access: access,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      icon: const Icon(Icons.event_note_outlined, size: 18),
                      label: const Text('Sesiones y pases'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: context.textOnBg,
                        side: BorderSide(color: context.divider),
                        minimumSize: const Size.fromHeight(
                          AppSizes.buttonHeight,
                        ),
                      ),
                      onPressed: () {
                        final router = GoRouter.of(context);
                        Navigator.pop(context);
                        router.push('${AppRoutes.myClassDetail}/$enrollmentId');
                      },
                    ),
                  ),
                  if (access.kind == ClassAccessKind.none) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        icon: const Icon(Icons.add_card, size: 18),
                        label: const Text('Comprar pase'),
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: AppColors.onPrimary,
                          minimumSize: const Size.fromHeight(
                            AppSizes.buttonHeight,
                          ),
                        ),
                        onPressed: () => _openPurchase(context, ref),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Tickets futuros de esta clase, el más próximo primero.
  List<ClassTicketModel> _ticketsForClass(List<ClassTicketModel> tickets) {
    final now = DateTime.now();
    final list =
        tickets
            .where(
              (t) =>
                  t.classId == danceClass.id &&
                  !t.sessionStartAt.isBefore(
                    now.subtract(const Duration(hours: 6)),
                  ),
            )
            .toList()
          ..sort((a, b) => a.sessionStartAt.compareTo(b.sessionStartAt));
    return list;
  }

  Future<void> _openPurchase(BuildContext context, WidgetRef ref) async {
    final enrollments = await ref.read(myEnrollmentsProvider.future);
    final enrollment = enrollments
        .where((e) => e.id == enrollmentId)
        .firstOrNull;
    if (enrollment == null || !context.mounted) return;
    final paid = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: context.cardBg,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppSizes.radiusLarge),
        ),
      ),
      builder: (_) => ClassPassPurchaseSheet(enrollment: enrollment),
    );
    if (paid == true && context.mounted) {
      ref.invalidate(myEnrollmentsProvider);
      ref.invalidate(myClassesOverviewProvider);
      Navigator.pop(context);
    }
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.danceClass});

  final ClassModel danceClass;

  @override
  Widget build(BuildContext context) {
    final logoUrl = organizationLogoUrl(danceClass.organizationLogoUrl);
    final orgName = danceClass.organizationName;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (orgName.isNotEmpty) ...[
          Row(
            children: [
              if (logoUrl != null)
                ClipOval(
                  child: CachedNetworkImage(
                    imageUrl: logoUrl,
                    width: 18,
                    height: 18,
                    fit: BoxFit.cover,
                    errorWidget: (_, _, _) => const Icon(
                      Icons.storefront_rounded,
                      size: 14,
                      color: AppColors.primary,
                    ),
                  ),
                )
              else
                const Icon(
                  Icons.storefront_rounded,
                  size: 14,
                  color: AppColors.primary,
                ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  orgName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textMuted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
        ],
        Text(
          danceClass.title,
          style: TextStyle(
            color: context.textOnBg,
            fontSize: 20,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
      ],
    );
  }
}

class _AccessBadge extends StatelessWidget {
  const _AccessBadge({required this.access, this.vipMembership});

  final ClassAccess access;
  final VipMembershipModel? vipMembership;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: access.color.withValues(alpha: 0.13),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(access.icon, size: 14, color: access.color),
          const SizedBox(width: 6),
          Text(
            switch (access.kind) {
              ClassAccessKind.vip =>
                vipMembership != null && vipMembership!.sessionsTotal > 0
                    ? 'Pase VIP: te quedan ${vipMembership!.sessionsRemaining} '
                          'de ${vipMembership!.sessionsTotal} sesiones'
                    : 'Pase VIP: entras a todas las clases',
              ClassAccessKind.monthly =>
                access.totalSessions > 0
                    ? 'Pase mensual: te quedan ${access.sessions} de '
                          '${access.totalSessions} sesiones'
                    : 'Pase mensual activo',
              ClassAccessKind.sessions =>
                access.totalSessions > 0
                    ? 'Pase: te quedan ${access.sessions} de '
                          '${access.totalSessions} sesiones'
                    : 'Pase de ${access.label}',
              ClassAccessKind.none => 'Sin pase activo',
            },
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
