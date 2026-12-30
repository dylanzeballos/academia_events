part of 'organization_payments_view.dart';

/// Confirma el correo con el que se registra el comercio en PagosYa.
/// Ese correo queda fijo y no se puede editar después en la página del banco.
class _MerchantEmailDialog extends StatefulWidget {
  const _MerchantEmailDialog({required this.initialEmail});

  final String initialEmail;

  @override
  State<_MerchantEmailDialog> createState() => _MerchantEmailDialogState();
}

class _MerchantEmailDialogState extends State<_MerchantEmailDialog> {
  late final TextEditingController _ctrl;
  final _formKey = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    _ctrl = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _confirm() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.of(context).pop(_ctrl.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: context.cardBg,
      title: Text(
        'Correo del comercio',
        style: TextStyle(color: context.textOnBg, fontWeight: FontWeight.w700),
      ),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Se usa para crear el comercio en PagosYa. Después no se puede '
              'editar desde la página del banco.',
              style: TextStyle(
                color: context.textMuted,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _ctrl,
              autofocus: true,
              keyboardType: TextInputType.emailAddress,
              style: TextStyle(color: context.textOnBg),
              decoration: const InputDecoration(
                labelText: 'Correo electrónico',
                prefixIcon: Icon(Icons.email_outlined),
              ),
              validator: AppValidators.email,
              onFieldSubmitted: (_) => _confirm(),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text('Cancelar', style: TextStyle(color: context.textMuted)),
        ),
        FilledButton(onPressed: _confirm, child: const Text('Activar')),
      ],
    );
  }
}

class _PlatformCommissionSectionState
    extends ConsumerState<_PlatformCommissionSection> {
  String? _paying;

  Future<void> _pay(PlatformCommissionInvoice invoice) async {
    setState(() => _paying = invoice.id);
    try {
      final checkout = await const PagosyaService().createCommissionCheckout(
        invoice.id,
      );
      if (!mounted) return;

      final paid = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PagosyaCheckoutScreen(checkout: checkout),
        ),
      );
      if (!mounted) return;

      ref.invalidate(orgPlatformCommissionsProvider(widget.organizationId));
      if (paid == true) {
        AppFeedback.success(context, 'Pago registrado.');
      }
    } catch (e) {
      if (mounted) AppFeedback.error(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _paying = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(
      orgPlatformCommissionsProvider(widget.organizationId),
    );

    return AppSectionCard(
      title: 'Comisión de Beat Dance',
      icon: Icons.percent_rounded,
      trailing: IconButton(
        tooltip: 'Actualizar comisiones',
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.refresh_rounded, size: 18),
        onPressed: () => ref.invalidate(
          orgPlatformCommissionsProvider(widget.organizationId),
        ),
      ),
      children: [
        async.when(
          loading: () => const LinearProgressIndicator(minHeight: 2),
          error: (e, _) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                friendlyError(e),
                style: TextStyle(color: context.textMuted, fontSize: 12.5),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
                onPressed: () => ref.invalidate(
                  orgPlatformCommissionsProvider(widget.organizationId),
                ),
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Reintentar'),
              ),
            ],
          ),
          data: (summary) => _content(context, summary),
        ),
      ],
    );
  }

  Widget _content(BuildContext context, PlatformCommissionSummary summary) {
    if (summary.isEmpty) {
      return Text(
        'Sin comisiones pendientes.',
        style: TextStyle(color: context.textMuted, fontSize: 12.5, height: 1.4),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Se cobra ${_percent(summary.commissionPercent)} % sobre las ventas '
          'confirmadas del período: ventas de clases y entradas de eventos.',
          style: TextStyle(
            color: context.textMuted,
            fontSize: 11.5,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Las ventas de clases incluyen pases de sesiones, pase mensual y '
          'Pase VIP.',
          style: TextStyle(
            color: context.textMuted,
            fontSize: 10.5,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${summary.dueCount} '
          '${summary.dueCount == 1 ? 'comisión pendiente' : 'comisiones pendientes'}'
          ' por ${_money(summary.totalDue, summary.currency)}.',
          style: TextStyle(
            color: context.textOnBg,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 10),
        for (final invoice in summary.invoices.take(5)) ...[
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.scaffoldBg,
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
              border: Border.all(color: context.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _periodLabel(invoice),
                        style: TextStyle(
                          color: context.textOnBg,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    AppStatusChip(
                      label: invoice.statusLabel,
                      color: invoice.isOverdue
                          ? AppColors.error
                          : AppColors.warning,
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  'Ventas confirmadas: '
                  '${_money(invoice.baseAmount, invoice.currency)} '
                  '(ventas de clases '
                  '${_money(invoice.baseClasses, invoice.currency)} + '
                  'entradas de eventos '
                  '${_money(invoice.baseEventSales, invoice.currency)})',
                  style: TextStyle(color: context.textMuted, fontSize: 11.5),
                ),
                const SizedBox(height: 2),
                Text(
                  'Cálculo: ${_money(invoice.baseAmount, invoice.currency)} × '
                  '${_percent(invoice.commissionPercent)} % = '
                  '${_money(invoice.amount, invoice.currency)}',
                  style: TextStyle(
                    color: context.textOnBg,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (invoice.dueAt != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    'Vence ${DateFormat('dd/MM/yyyy HH:mm').format(invoice.dueAt!)}',
                    style: TextStyle(
                      color: invoice.isOverdue
                          ? AppColors.error
                          : context.textMuted,
                      fontSize: 11,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                if (_paying == invoice.id)
                  const LinearProgressIndicator(minHeight: 2)
                else
                  FilledButton.icon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(0, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                    ),
                    onPressed: _paying == null ? () => _pay(invoice) : null,
                    icon: const Icon(Icons.qr_code_2, size: 18),
                    label: const Text('Pagar con QR'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (summary.invoices.length > 5)
          Text(
            'Se muestran 5 de ${summary.invoices.length} facturas.',
            style: TextStyle(color: context.textMuted, fontSize: 11.5),
          ),
      ],
    );
  }

  String _periodLabel(PlatformCommissionInvoice invoice) {
    final start = invoice.periodStart;
    final end = invoice.periodEnd;
    if (start == null || end == null) return 'Período semanal';
    final format = DateFormat('dd/MM');
    final lastDay = end.subtract(const Duration(days: 1));
    return 'Semana ${format.format(start)} – ${format.format(lastDay)}';
  }

  String _percent(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';

  String _money(double value, String currency) => formatMoney(value, currency);
}
