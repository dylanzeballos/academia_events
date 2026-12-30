part of 'organization_payments_view.dart';

/// Cobros QR de la academia.
/// El comercio conecta su propio banco; la plataforma solo lo acompaña.
class OrganizationPaymentsView extends ConsumerStatefulWidget {
  const OrganizationPaymentsView({super.key, required this.organizationId});

  final String organizationId;

  @override
  ConsumerState<OrganizationPaymentsView> createState() =>
      _OrganizationPaymentsViewState();
}

class _OrganizationPaymentsViewState
    extends ConsumerState<OrganizationPaymentsView> {
  static const _service = PagosyaService();

  Map<String, dynamic>? _account;
  Map<String, dynamic>? _summary;
  String? _orgEmail;
  bool? _canManage;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final userId = supabase.auth.currentUser?.id;
      final results = await Future.wait<dynamic>([
        if (userId != null)
          supabase
              .from('organization_members')
              .select('role')
              .eq('organization_id', widget.organizationId)
              .eq('user_id', userId)
              .eq('is_active', true)
              .maybeSingle()
        else
          Future<dynamic>.value(null),
        supabase
            .from('organization_payment_accounts')
            .select('affiliate_id, bank_status, branding_mode, payment_ui')
            .eq('organization_id', widget.organizationId)
            .maybeSingle(),
        supabase
            .from('organizations')
            .select('email')
            .eq('id', widget.organizationId)
            .maybeSingle(),
      ]);

      final member = results[0] as Map<String, dynamic>?;
      final role = member?['role']?.toString();
      final orgRow = results[2] as Map<String, dynamic>?;

      if (!mounted) return;
      setState(() {
        _canManage = role != null && const {'owner', 'admin'}.contains(role);
        _account = results[1] as Map<String, dynamic>?;
        _orgEmail = orgRow?['email']?.toString();
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = friendlyError(e);
        _canManage = false;
        _loading = false;
      });
    }
  }

  Future<void> _adjust(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      if (mounted) AppFeedback.error(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _activate() async {
    final initialEmail = (_orgEmail ?? supabase.auth.currentUser?.email ?? '')
        .trim();
    final email = await showDialog<String>(
      context: context,
      builder: (_) => _MerchantEmailDialog(initialEmail: initialEmail),
    );
    if (email == null || !mounted) return;

    await _adjust(() async {
      await _service.merchantCreate(widget.organizationId, email: email);
      await _load();
      if (mounted) {
        AppFeedback.success(context, 'Cuenta de cobros creada.');
      }
    });
  }

  Future<void> _refreshStatus() => _adjust(() async {
    final summary = await _service.merchantSummary(widget.organizationId);
    await _load();
    if (!mounted) return;
    setState(() => _summary = summary);
    AppFeedback.success(context, 'Estado actualizado.');
  });

  Future<void> _openSession(Future<Map<String, dynamic>> Function() action) =>
      _adjust(() async {
        final result = await action();
        final url = result['url'] as String?;
        if (url == null || url.isEmpty) {
          throw Exception('El servicio de cobros no devolvió un enlace válido');
        }
        final ok = await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
        if (!ok && mounted) {
          AppFeedback.error(context, 'No se pudo abrir el enlace de cobros.');
        }
      });

  @override
  Widget build(BuildContext context) {
    if (_loading) return const LoadingIndicator();
    if (_canManage != true) return const PagosyaNoPermission();

    return AppResponsiveBody(
      maxWidth: 760,
      child: RefreshIndicator(
        color: AppColors.primary,
        onRefresh: _load,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Text(
              'Cobros QR',
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              AppInfoCard(
                icon: Icons.error_outline,
                color: AppColors.error,
                title: 'No se pudo cargar el estado',
                message: _error!,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh),
                label: const Text('Reintentar'),
              ),
              const SizedBox(height: 16),
            ],
            if (_account == null)
              PagosyaOnboardingCard(busy: _busy, onActivate: _activate)
            else ...[
              PagosyaBankStatusCard(
                account: _account!,
                summary: _summary,
                merchantEmail: _orgEmail,
              ),
              const SizedBox(height: 12),
              PagosyaPaymentsActions(
                busy: _busy,
                onConnectBank: () => _openSession(
                  () => _service.bankSession(widget.organizationId),
                ),
                onRefresh: _refreshStatus,
                onCommissions: () => _openSession(
                  () => _service.commissionSession(widget.organizationId),
                ),
              ),
              const SizedBox(height: 12),
              AppSectionCard(
                title: 'ID de comercio',
                icon: Icons.badge_outlined,
                trailing: IconButton(
                  tooltip: 'Copiar ID',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  onPressed: () async {
                    await Clipboard.setData(
                      ClipboardData(
                        text: _account!['affiliate_id']?.toString() ?? '',
                      ),
                    );
                    if (context.mounted) {
                      AppFeedback.success(context, 'ID copiado.');
                    }
                  },
                ),
                children: [
                  SelectableText(
                    _account!['affiliate_id']?.toString() ?? '-',
                    style: TextStyle(
                      color: context.textOnBg,
                      fontSize: 12.5,
                      fontFamily: 'monospace',
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 12),
            _PlatformCommissionSection(organizationId: widget.organizationId),
          ],
        ),
      ),
    );
  }
}

/// Comisión de Beat Dance que debe la academia (membresías y publicación de
/// eventos). La puede pagar desde acá o el admin desde el panel central.
class _PlatformCommissionSection extends ConsumerStatefulWidget {
  const _PlatformCommissionSection({required this.organizationId});

  final String organizationId;

  @override
  ConsumerState<_PlatformCommissionSection> createState() =>
      _PlatformCommissionSectionState();
}
