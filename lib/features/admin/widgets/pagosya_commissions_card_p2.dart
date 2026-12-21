part of 'pagosya_commissions_card.dart';

class _PagosyaCommissionsCardState
    extends ConsumerState<PagosyaCommissionsCard> {
  static const _service = PagosyaService();

  bool _busy = false;
  String? _busyInvoice;

  Future<void> _editPercent(double current) async {
    final text = await showAppPrompt(
      context,
      title: 'Comisión de Beat Dance',
      message:
          'Porcentaje que se cobra a cada academia sobre sus ventas '
          'confirmadas (pases, mensuales, VIP y entradas). Se aplica a los '
          'períodos nuevos; las facturas emitidas conservan su porcentaje.',
      label: 'Porcentaje (%)',
      initialValue: current == current.roundToDouble()
          ? current.toStringAsFixed(0)
          : current.toString(),
      confirmLabel: 'Guardar',
    );
    if (text == null || !mounted) return;

    final normalized = text.replaceAll('%', '').replaceAll(',', '.').trim();
    final percent = double.tryParse(normalized);
    if (percent == null || percent < 0 || percent > 100) {
      AppFeedback.warning(context, 'Ingresa un porcentaje entre 0 y 100.');
      return;
    }

    setState(() => _busy = true);
    try {
      await _service.setCommissionPercent(percent);
      ref.invalidate(adminPlatformCommissionsProvider);
      if (mounted) AppFeedback.success(context, 'Porcentaje actualizado.');
    } catch (e) {
      if (mounted) AppFeedback.error(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _generateQr(PlatformCommissionInvoice invoice) async {
    setState(() => _busyInvoice = invoice.id);
    try {
      final checkout = await _service.createCommissionCheckout(invoice.id);
      if (!mounted) return;

      final paid = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => PagosyaCheckoutScreen(checkout: checkout),
        ),
      );
      if (!mounted) return;
      ref.invalidate(adminPlatformCommissionsProvider);
      if (paid == true) {
        AppFeedback.success(context, 'Comisión pagada y registrada.');
      }
    } catch (e) {
      if (mounted) AppFeedback.error(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busyInvoice = null);
    }
  }

  Future<void> _markPaid(PlatformCommissionInvoice invoice) async {
    final reference = await showAppPrompt(
      context,
      title: 'Marcar comisión como pagada',
      message:
          'Usalo solo si verificaste el pago por fuera de la pasarela de pagos. '
          'Academia: ${invoice.organizationName}.',
      label: 'Referencia o comprobante (opcional)',
      confirmLabel: 'Continuar',
    );
    if (reference == null || !mounted) return;

    final ok = await showAppConfirm(
      context,
      title: 'Confirmar pago',
      message:
          '¿Marcar como pagada la comisión de ${invoice.organizationName} '
          'por ${_money(invoice.amount, invoice.currency)}?',
      confirmLabel: 'Marcar pagada',
      icon: Icons.verified_outlined,
    );
    if (!ok || !mounted) return;

    setState(() => _busyInvoice = invoice.id);
    try {
      await _service.markCommissionPaid(
        invoice.id,
        reference: reference.trim().isEmpty ? null : reference.trim(),
      );
      ref.invalidate(adminPlatformCommissionsProvider);
      if (mounted) {
        AppFeedback.success(context, 'Comisión marcada como pagada.');
      }
    } catch (e) {
      if (mounted) AppFeedback.error(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busyInvoice = null);
    }
  }

  Future<void> _generatePeriod() async {
    setState(() => _busy = true);
    try {
      final created = await _service.generatePlatformCommissions();
      ref.invalidate(adminPlatformCommissionsProvider);
      if (!mounted) return;
      AppFeedback.success(
        context,
        created == 0
            ? 'No hay comisiones nuevas para el período cerrado.'
            : 'Se generaron $created facturas de comisión.',
      );
    } catch (e) {
      if (mounted) AppFeedback.error(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(adminPlatformCommissionsProvider);

    return AppSectionCard(
      title: 'Comisión de Beat Dance',
      icon: Icons.percent_rounded,
      trailing: IconButton(
        tooltip: 'Actualizar comisiones',
        visualDensity: VisualDensity.compact,
        icon: const Icon(Icons.refresh_rounded, size: 18),
        onPressed: _busy
            ? null
            : () => ref.invalidate(adminPlatformCommissionsProvider),
      ),
      children: [
        async.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LinearProgressIndicator(minHeight: 2),
          ),
          error: (e, _) => _ErrorBlock(
            message: friendlyError(e),
            onRetry: () => ref.invalidate(adminPlatformCommissionsProvider),
          ),
          data: (summary) => _content(context, summary),
        ),
      ],
    );
  }

  Widget _content(BuildContext context, PlatformCommissionSummary summary) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Se cobra sobre las ventas confirmadas de cada academia: ventas de '
          'clases (pases de sesiones, pase mensual y Pase VIP) y entradas de '
          'eventos. El ciclo cierra el domingo a las 00:00 y vence el lunes a '
          'las 08:00 (Bolivia).',
          style: TextStyle(
            color: context.textMuted,
            fontSize: 12.5,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _Metric(
                label: 'Porcentaje',
                value: '${_number(summary.commissionPercent)} %',
                color: AppColors.primary,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Metric(
                label: 'Por cobrar',
                value: '${summary.dueCount}',
                color: summary.overdueCount > 0
                    ? AppColors.error
                    : AppColors.success,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Metric(
                label: 'Total',
                value: _money(summary.totalDue, summary.currency),
                color: AppColors.warning,
              ),
            ),
          ],
        ),
        if (summary.overdueCount > 0) ...[
          const SizedBox(height: 8),
          Text(
            '${summary.overdueCount} '
            '${summary.overdueCount == 1 ? 'comisión vencida' : 'comisiones vencidas'}.'
            ' El QR se sigue pudiendo generar.',
            style: const TextStyle(color: AppColors.error, fontSize: 12),
          ),
        ],
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: _busy
                  ? null
                  : () => _editPercent(summary.commissionPercent),
              icon: const Icon(Icons.tune_rounded, size: 18),
              label: const Text('Porcentaje'),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: _busy ? null : _generatePeriod,
              icon: const Icon(Icons.calculate_outlined, size: 18),
              label: const Text('Recalcular período'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (summary.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: context.scaffoldBg,
              borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
              border: Border.all(color: context.divider),
            ),
            child: Text(
              'Sin comisiones pendientes. Cuando cierre el período se generan '
              'las facturas automáticamente.',
              style: TextStyle(color: context.textMuted, fontSize: 12.5),
            ),
          )
        else
          for (final invoice in summary.invoices.take(6)) ...[
            _InvoiceRow(
              invoice: invoice,
              busy: _busyInvoice == invoice.id,
              onQr: _busyInvoice == null ? () => _generateQr(invoice) : null,
              onMarkPaid: _busyInvoice == null
                  ? () => _markPaid(invoice)
                  : null,
            ),
            const SizedBox(height: 8),
          ],
        if (summary.invoices.length > 6)
          Text(
            'Se muestran 6 de ${summary.invoices.length}. Las demás siguen '
            'disponibles desde la base de datos.',
            style: TextStyle(color: context.textMuted, fontSize: 11.5),
          ),
        if (summary.brandingMode == 'white_label') ...[
          const SizedBox(height: 8),
          Row(
            children: [
              const Icon(
                Icons.verified_rounded,
                size: 14,
                color: AppColors.success,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'QR en modo White Label (sin sello de la pasarela).',
                  style: TextStyle(color: context.textMuted, fontSize: 11.5),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  String _number(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';

  String _money(double value, String currency) => formatMoney(value, currency);
}
