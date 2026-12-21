part of 'pagosya_commissions_card.dart';

class _InvoiceRow extends StatelessWidget {
  const _InvoiceRow({
    required this.invoice,
    required this.busy,
    required this.onQr,
    required this.onMarkPaid,
  });

  final PlatformCommissionInvoice invoice;
  final bool busy;
  final VoidCallback? onQr;
  final VoidCallback? onMarkPaid;

  @override
  Widget build(BuildContext context) {
    final color = invoice.isOverdue ? AppColors.error : AppColors.warning;
    final period = _periodLabel(invoice);

    return Container(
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
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      invoice.organizationName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: context.textOnBg,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      period,
                      style: TextStyle(
                        color: context.textMuted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _money(invoice.amount, invoice.currency),
                    style: TextStyle(
                      color: context.textOnBg,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  AppStatusChip(label: invoice.statusLabel, color: color),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Ventas confirmadas: ${_money(invoice.baseAmount, invoice.currency)} '
            '(ventas de clases ${_money(invoice.baseClasses, invoice.currency)} + '
            'entradas de eventos ${_money(invoice.baseEventSales, invoice.currency)})',
            style: TextStyle(color: context.textMuted, fontSize: 11),
          ),
          const SizedBox(height: 2),
          Text(
            'Cálculo: ${_money(invoice.baseAmount, invoice.currency)} × '
            '${_percent(invoice.commissionPercent)} % = '
            '${_money(invoice.amount, invoice.currency)}',
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 8),
          if (busy)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 6),
              child: LinearProgressIndicator(minHeight: 2),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 4,
              children: [
                FilledButton.icon(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                  ),
                  onPressed: onQr,
                  icon: const Icon(Icons.qr_code_2, size: 18),
                  label: const Text('Generar QR'),
                ),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 44),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: onMarkPaid,
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('Marcar pagada'),
                ),
              ],
            ),
        ],
      ),
    );
  }

  String _periodLabel(PlatformCommissionInvoice invoice) {
    final start = invoice.periodStart;
    final end = invoice.periodEnd;
    if (start == null || end == null) return 'Período semanal';
    final format = DateFormat('dd/MM');
    final lastDay = end.subtract(const Duration(days: 1));
    return '${format.format(start)} – ${format.format(lastDay)}';
  }

  String _money(double value, String currency) => formatMoney(value, currency);

  String _percent(double value) =>
      value == value.roundToDouble() ? value.toStringAsFixed(0) : '$value';
}

class _Metric extends StatelessWidget {
  const _Metric({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: context.textMuted, fontSize: 10.5),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorBlock extends StatelessWidget {
  const _ErrorBlock({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          message,
          style: TextStyle(color: context.textMuted, fontSize: 12.5),
        ),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: onRetry,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Reintentar'),
        ),
      ],
    );
  }
}
