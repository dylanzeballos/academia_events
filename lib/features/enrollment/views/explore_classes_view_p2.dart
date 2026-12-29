part of 'explore_classes_view.dart';

class _OrganizationAvatar extends StatelessWidget {
  const _OrganizationAvatar({required this.organization});

  final OrganizationWithClasses organization;

  static const double _size = 34;

  @override
  Widget build(BuildContext context) {
    final logoUrl = organization.logoUrl;
    if (logoUrl == null || logoUrl.isEmpty) {
      return Container(
        width: _size,
        height: _size,
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.12),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.storefront_rounded,
          size: 17,
          color: AppColors.primary,
        ),
      );
    }

    return ClipOval(
      child: CachedNetworkImage(
        imageUrl: logoUrl,
        width: _size,
        height: _size,
        fit: BoxFit.cover,
        placeholder: (_, _) => Container(
          width: _size,
          height: _size,
          color: context.divider.withValues(alpha: 0.25),
        ),
        errorWidget: (_, _, _) => Container(
          width: _size,
          height: _size,
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.storefront_rounded,
            size: 17,
            color: AppColors.primary,
          ),
        ),
      ),
    );
  }
}

class _PickOrganization extends StatelessWidget {
  const _PickOrganization();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Text(
          'Elige una academia para ver su horario semanal.',
          textAlign: TextAlign.center,
          style: TextStyle(color: context.textMuted, fontSize: 13.5),
        ),
      ),
    );
  }
}

class _NoOrganizations extends StatelessWidget {
  const _NoOrganizations();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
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
                Icons.storefront_rounded,
                size: 34,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'No hay academias disponibles',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300),
              child: Text(
                'Aquí aparecen academias activas con membresía vigente y '
                'clases publicadas.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.textMuted,
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VipPlanCard extends ConsumerStatefulWidget {
  const _VipPlanCard({required this.organizationId});

  final String organizationId;

  @override
  ConsumerState<_VipPlanCard> createState() => _VipPlanCardState();
}

class _VipPlanCardState extends ConsumerState<_VipPlanCard> {
  bool _busy = false;

  Future<void> _buy() async {
    setState(() => _busy = true);
    try {
      final checkout = await const PagosyaService().createCheckout(
        kind: 'vip_membership',
        referenceId: widget.organizationId,
      );
      if (!mounted) return;
      final paid = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PagosyaCheckoutScreen(checkout: checkout),
        ),
      );
      if (paid == true) {
        ref.invalidate(myVipMembershipsProvider);
        ref.invalidate(myEnrollmentsProvider);
        ref.invalidate(myClassesOverviewProvider);
        if (mounted) AppFeedback.success(context, 'Pase VIP activado.');
      }
    } catch (e) {
      if (mounted) AppFeedback.error(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final planAsync = ref.watch(vipPlanProvider(widget.organizationId));
    return planAsync.when(
      loading: () => const SizedBox(height: 120, child: LoadingIndicator()),
      error: (_, _) => const _NoVipPlan(),
      data: (plan) {
        if (plan == null) return const _NoVipPlan();
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.primary,
                AppColors.primary.withValues(alpha: 0.7),
              ],
            ),
            borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.stars_rounded,
                    color: AppColors.onPrimary,
                    size: 22,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      plan.name,
                      style: const TextStyle(
                        color: AppColors.onPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${plan.price.toStringAsFixed(0)} ${plan.currency}',
                    style: const TextStyle(
                      color: AppColors.onPrimary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                plan.includesAllClasses
                    ? '${plan.sessionsCount} sesiones · acceso a todas las clases publicadas de la academia.'
                    : '${plan.sessionsCount} sesiones · acceso a ${plan.classCount} clases seleccionadas.',
                style: TextStyle(
                  color: AppColors.onPrimary.withValues(alpha: 0.85),
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.onPrimary,
                    foregroundColor: AppColors.primary,
                  ),
                  onPressed: _busy ? null : _buy,
                  icon: _busy
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.qr_code_2, size: 18),
                  label: Text(
                    _busy ? 'Generando cobro...' : 'Comprar Pase VIP',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _NoVipPlan extends StatelessWidget {
  const _NoVipPlan();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Text(
        'Esta academia no ofrece Pase VIP por ahora.',
        textAlign: TextAlign.center,
        style: TextStyle(color: context.textMuted, fontSize: 13.5),
      ),
    );
  }
}
