part of 'class_pass_purchase_sheet.dart';

class _ClassPassPurchaseSheetState
    extends ConsumerState<ClassPassPurchaseSheet> {
  _PurchaseMode _mode = _PurchaseMode.sessions;
  final Set<String> _selectedSessions = {};
  bool _busy = false;
  String? _error;

  /// Oferta de pase mensual (null si la clase no la ofrece).
  Map<String, dynamic>? _monthlyOffer;
  String? _monthlyReason;
  bool _loadingMonthly = true;

  /// `null` mientras se cargan las sesiones; `false` si no hay ninguna.
  bool? _hasSessions;

  @override
  void initState() {
    super.initState();
    _loadMonthlyOffer();
  }

  Future<void> _loadMonthlyOffer() async {
    if (!_loadingMonthly) {
      setState(() => _loadingMonthly = true);
    }
    try {
      final data = await ref
          .read(classPurchaseRepositoryProvider)
          .quoteMonthly(widget.enrollment.id);
      if (!mounted) return;
      final offered = data['success'] == true;
      setState(() {
        _monthlyOffer = offered ? data : null;
        _monthlyReason = offered ? null : (data['reason'] as String?);
        _loadingMonthly = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _monthlyOffer = null;
        _monthlyReason = friendlyError(e);
        _loadingMonthly = false;
      });
    }
  }

  Future<void> _pay(_PurchaseMode mode) async {
    setState(() {
      _busy = true;
      _error = null;
    });

    try {
      Future<PagosyaCheckout> requestCheckout() {
        switch (mode) {
          case _PurchaseMode.sessions:
            return const PagosyaService().createCheckout(
              kind: 'class_pass',
              referenceId: widget.enrollment.id,
              sessionIds: _selectedSessions.toList(),
            );
          case _PurchaseMode.monthly:
            return const PagosyaService().createCheckout(
              kind: 'class_monthly',
              referenceId: widget.enrollment.id,
            );
          case _PurchaseMode.vip:
            final orgId = widget.enrollment.organizationId;
            if (orgId == null) {
              throw const TicketException(
                'No se pudo identificar la academia.',
              );
            }
            return const PagosyaService().createCheckout(
              kind: 'vip_membership',
              referenceId: orgId,
            );
        }
      }

      if (mode == _PurchaseMode.sessions && _selectedSessions.isEmpty) {
        setState(() {
          _busy = false;
          _error = 'Selecciona al menos una sesión.';
        });
        return;
      }

      final data = await requestCheckout();

      if (!mounted) return;

      final paid = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PagosyaCheckoutScreen(checkout: data),
        ),
      );

      if (paid == true) {
        ref.invalidate(myClassPassesProvider);
        ref.invalidate(myClassTicketsProvider);
        ref.invalidate(classPassQuoteProvider(widget.enrollment.id));
        ref.invalidate(myVipMembershipsProvider);
        ref.invalidate(myEnrollmentsProvider);
        ref.invalidate(myClassesOverviewProvider);
        if (mounted) Navigator.of(context).pop(true);
      }
    } on TicketException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final orgId = widget.enrollment.organizationId;
    final vipPlan = orgId == null
        ? null
        : ref.watch(vipPlanProvider(orgId)).value;

    final hasMonthly = _monthlyOffer != null;
    final hasVip = vipPlan != null;
    final hasSessions = _hasSessions ?? true;

    // Solo las opciones que la academia realmente ofrece.
    final modes = <_PurchaseMode>[
      if (hasSessions) _PurchaseMode.sessions,
      if (hasMonthly) _PurchaseMode.monthly,
      if (hasVip) _PurchaseMode.vip,
    ];

    // Si la opción elegida ya no está disponible, cae en otra.
    final mode = modes.contains(_mode)
        ? _mode
        : (modes.isEmpty ? _PurchaseMode.sessions : modes.first);

    final hasOfferForMode = switch (mode) {
      _PurchaseMode.sessions => hasSessions,
      _PurchaseMode.monthly => hasMonthly,
      _PurchaseMode.vip => hasVip,
    };
    final canPress =
        hasOfferForMode &&
        !_busy &&
        (mode != _PurchaseMode.sessions || _selectedSessions.isNotEmpty);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Comprar acceso',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.textOnBg,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.enrollment.classTitle ?? 'Clase',
                textAlign: TextAlign.center,
                style: TextStyle(color: context.textMuted, fontSize: 13),
              ),
              const SizedBox(height: 16),
              if (modes.length > 1) ...[
                SegmentedButton<_PurchaseMode>(
                  segments: [
                    if (hasSessions)
                      const ButtonSegment(
                        value: _PurchaseMode.sessions,
                        label: Text('Sesiones'),
                        icon: Icon(Icons.event_available, size: 18),
                      ),
                    if (hasMonthly)
                      const ButtonSegment(
                        value: _PurchaseMode.monthly,
                        label: Text('Mensual'),
                        icon: Icon(Icons.calendar_month, size: 18),
                      ),
                    if (hasVip)
                      const ButtonSegment(
                        value: _PurchaseMode.vip,
                        label: Text('VIP'),
                        icon: Icon(Icons.stars_rounded, size: 18),
                      ),
                  ],
                  selected: {mode},
                  onSelectionChanged: _busy
                      ? null
                      : (value) => setState(() {
                          _mode = value.first;
                          _error = null;
                        }),
                ),
                const SizedBox(height: 18),
              ],
              if (!hasOfferForMode)
                _NoOfferMessage(reason: _monthlyReason)
              else ...[
                if (mode == _PurchaseMode.sessions)
                  _SessionsSelector(
                    enrollment: widget.enrollment,
                    selected: _selectedSessions,
                    money: _money,
                    onAvailability: (has) {
                      if (_hasSessions == has) return;
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (mounted) setState(() => _hasSessions = has);
                      });
                    },
                    onToggle: (id) => setState(() {
                      if (!_selectedSessions.add(id)) {
                        _selectedSessions.remove(id);
                      }
                    }),
                  )
                else if (mode == _PurchaseMode.monthly)
                  _MonthlyCard(
                    offer: _monthlyOffer,
                    loading: _loadingMonthly,
                    reason: _monthlyReason,
                    money: _money,
                    onRetry: _loadMonthlyOffer,
                  )
                else
                  _VipCard(organizationId: orgId, money: _money),
                const SizedBox(height: 18),
                if (_error != null) ...[
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: AppColors.error,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.onPrimary,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(
                        AppSizes.radiusMedium,
                      ),
                    ),
                  ),
                  onPressed: canPress ? () => _pay(mode) : null,
                  icon: _busy
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.qr_code_2),
                  label: Text(
                    _busy ? 'Generando cobro...' : 'Pagar con QR',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'El acceso se activa automáticamente al confirmarse el pago.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.textMuted, fontSize: 12),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
