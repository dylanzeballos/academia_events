part of 'organization_membership_view.dart';

class OrganizationMembershipView extends StatefulWidget {
  const OrganizationMembershipView({super.key, required this.organizationId});
  final String organizationId;

  @override
  State<OrganizationMembershipView> createState() =>
      _OrganizationMembershipViewState();
}

class _OrganizationMembershipViewState
    extends State<OrganizationMembershipView> {
  /// Días antes del vencimiento en los que se habilita renovar.
  static const int renewalWindowDays = 7;

  final _service = const MembershipService();
  late Future<List<dynamic>> _data;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _data = _load();
  }

  Future<List<dynamic>> _load() => Future.wait([
    _service.fetchOrganizationMemberships(widget.organizationId),
    _service.fetchPlans(),
  ]);

  Future<void> _reload() async {
    final future = _load();
    setState(() {
      _data = future;
    });
    await future;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<dynamic>>(
      future: _data,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const LoadingIndicator();
        }
        if (snapshot.hasError) {
          return AppErrorState(
            message: 'No se pudo cargar la información de membresía.',
            onRetry: _reload,
          );
        }
        final memberships = snapshot.data![0] as List<Map<String, dynamic>>;
        final plans = snapshot.data![1] as List<Map<String, dynamic>>;

        final visibleMemberships = memberships
            .where(_isVisibleMembership)
            .toList();
        final active = _activeMembership(memberships);
        final pending = _pendingMembership(memberships);
        final activeEnd = active == null
            ? null
            : DateTime.tryParse(active['current_period_end']?.toString() ?? '')
                  ?.toLocal();
        final canRenewNow =
            active != null &&
            activeEnd != null &&
            activeEnd.difference(DateTime.now()) <=
                const Duration(days: renewalWindowDays);

        return RefreshIndicator(
          color: AppColors.primary,
          onRefresh: _reload,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _SectionTitle(
                title: 'Estado de la membresía',
                subtitle: 'La membresía mantiene la academia activa y habilita la publicación.',
              ),
              const SizedBox(height: 12),
              if (visibleMemberships.isEmpty)
                const _NoMembershipCard()
              else
                for (final membership in visibleMemberships)
                  _MembershipStatusCard(membership: membership),
              const SizedBox(height: 24),
              if (active != null && !canRenewNow)
                _RenewalNotice(
                  endsAt: activeEnd,
                  from: activeEnd?.subtract(
                    const Duration(days: renewalWindowDays),
                  ),
                )
              else if (pending != null)
                _PendingPaymentCard(
                  busy: _busy,
                  onContinue: () =>
                      _pay(subscriptionId: pending['id'].toString()),
                )
              else ...[
                _SectionTitle(
                  title: active != null
                      ? 'Renovar membresía'
                      : 'Planes disponibles',
                  subtitle: active != null
                      ? 'La renovación se suma al período que todavía tienes.'
                      : 'Pagas con QR y la membresía se activa al confirmarse.',
                ),
                const SizedBox(height: 12),
                if (plans.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'La plataforma todavía no publicó planes.',
                      style: TextStyle(color: context.textMuted, fontSize: 13),
                    ),
                  )
                else
                  for (final plan in plans)
                    _PlanOfferCard(
                      plan: plan,
                      busy: _busy,
                      label: active != null ? 'Renovar' : 'Comprar',
                      onBuy: () => _purchase(plan, isRenewal: active != null),
                    ),
              ],
              const SizedBox(height: 70),
            ],
          ),
        );
      },
    );
  }

  /// Solo se muestran las que importan para pagar o renovar: activas vigentes
  /// y pagos pendientes. Las vencidas y canceladas quedan ocultas.
  bool _isVisibleMembership(Map<String, dynamic> membership) {
    final status = membership['status']?.toString();
    if (status == 'pending' || status == 'past_due') return true;
    if (status != 'active') return false;
    final end = DateTime.tryParse(
      membership['current_period_end']?.toString() ?? '',
    )?.toLocal();
    return end == null || end.isAfter(DateTime.now());
  }

  Map<String, dynamic>? _activeMembership(List<Map<String, dynamic>> list) {
    final now = DateTime.now();
    Map<String, dynamic>? best;
    DateTime? bestEnd;

    for (final membership in list) {
      if (membership['status'] != 'active') continue;
      final end = DateTime.tryParse(
        membership['current_period_end']?.toString() ?? '',
      )?.toLocal();
      if (end != null && !end.isAfter(now)) continue;
      if (best == null ||
          (end != null && (bestEnd == null || end.isAfter(bestEnd)))) {
        best = membership;
        bestEnd = end;
      }
    }
    return best;
  }

  Map<String, dynamic>? _pendingMembership(List<Map<String, dynamic>> list) {
    for (final membership in list) {
      if (membership['status'] == 'pending') return membership;
    }
    return null;
  }

  /// Compra o renovación directa: registra la suscripción pendiente y genera
  /// el QR de pago. Si el servicio de cobros no está conectado, muestra el error exacto.
  Future<void> _purchase(
    Map<String, dynamic> plan, {
    required bool isRenewal,
  }) async {
    setState(() => _busy = true);
    try {
      final result = isRenewal
          ? await _service.renew(
              organizationId: widget.organizationId,
              planId: plan['id'].toString(),
            )
          : await _service.request(
              organizationId: widget.organizationId,
              planId: plan['id'].toString(),
            );

      final subscriptionId = result['subscription_id']?.toString();
      if (subscriptionId == null || subscriptionId.isEmpty) {
        throw Exception(
          'La membresía no se pudo registrar (sin subscription_id).',
        );
      }
      await _pay(subscriptionId: subscriptionId, keepBusy: true);
    } catch (e) {
      if (mounted) AppFeedback.error(context, _errorText(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pay({
    required String subscriptionId,
    bool keepBusy = false,
  }) async {
    if (!keepBusy && mounted) setState(() => _busy = true);
    try {
      final checkout = await const PagosyaService().createCheckout(
        kind: 'membership',
        referenceId: subscriptionId,
      );
      if (!mounted) return;

      final paid = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PagosyaCheckoutScreen(checkout: checkout),
        ),
      );

      await _reload();
      if (mounted && paid == true) {
        AppFeedback.success(context, 'Membresía activada correctamente.');
      }
    } catch (e) {
      if (mounted) AppFeedback.error(context, _errorText(e));
    } finally {
      if (mounted && !keepBusy) setState(() => _busy = false);
    }
  }

  /// Mensaje limpio: sin el volcado de `PostgrestException`.
  String _errorText(Object error) =>
      error.toString().replaceFirst('Exception: ', '');
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: context.textOnBg,
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: 2),
          Text(
            subtitle!,
            style: TextStyle(
              color: context.textMuted,
              fontSize: 12.5,
              height: 1.35,
            ),
          ),
        ],
      ],
    );
  }
}
