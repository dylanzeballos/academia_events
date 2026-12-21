part of 'pagosya_admin_cards.dart';

/// Precio único de publicación de eventos para todas las academias.
class PagosyaPublicationPriceCard extends StatelessWidget {
  const PagosyaPublicationPriceCard({
    super.key,
    required this.price,
    required this.busy,
    required this.onEdit,
    this.error,
  });

  final double? price;
  final bool busy;
  final VoidCallback onEdit;
  final String? error;

  String get _formattedPrice {
    final value = price;
    if (value == null || value <= 0) return 'Sin configurar';
    final decimals = value == value.roundToDouble() ? 0 : 2;
    return 'Bs ${value.toStringAsFixed(decimals)}';
  }

  @override
  Widget build(BuildContext context) {
    return AppSectionCard(
      title: 'Publicación de eventos',
      icon: Icons.sell_outlined,
      children: [
        Text(
          'Precio único que paga cualquier academia para publicar un '
          'evento. Se usa al generar el QR desde el panel.',
          style: TextStyle(color: context.textMuted, fontSize: 13, height: 1.4),
        ),
        const SizedBox(height: 14),
        Text(
          'Precio actual',
          style: TextStyle(
            color: context.textMuted,
            fontSize: 11.5,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          _formattedPrice,
          style: TextStyle(
            color: context.textOnBg,
            fontSize: 24,
            fontWeight: FontWeight.w700,
            height: 1.2,
          ),
        ),
        if (error != null) ...[
          const SizedBox(height: 6),
          Text(
            'No se pudo guardar el precio: $error',
            style: TextStyle(color: AppColors.error, fontSize: 12),
          ),
        ],
        const SizedBox(height: 14),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: busy ? null : onEdit,
          icon: const Icon(Icons.edit_outlined, size: 18),
          label: Text(
            price == null || price! <= 0
                ? 'Configurar precio'
                : 'Cambiar precio',
          ),
        ),
      ],
    );
  }
}

/// Comisión que PagosYa le cobra a la plataforma por membresías y
/// publicación de eventos (cuenta de la plataforma, no de las academias).
class PagosyaPlatformCommissionCard extends StatelessWidget {
  const PagosyaPlatformCommissionCard({
    super.key,
    required this.busy,
    required this.onOpen,
    this.ratePercent,
    this.brandingMode,
    this.overdueAmount,
    this.blockReason,
    this.checkoutAllowed,
  });

  final bool busy;
  final VoidCallback onOpen;
  final double? ratePercent;
  final String? brandingMode;
  final double? overdueAmount;
  final String? blockReason;
  final bool? checkoutAllowed;

  String get _rateLabel {
    final rate = ratePercent;
    if (rate == null) return 'según el modo configurado en la pasarela';
    final value = rate == rate.roundToDouble()
        ? rate.toStringAsFixed(0)
        : rate.toString();
    final mode = brandingMode == 'white_label' ? 'White Label' : 'Embedded';
    return '$value % · $mode';
  }

  @override
  Widget build(BuildContext context) {
    final overdue = overdueAmount ?? 0;
    final blocked = checkoutAllowed == false || overdue > 0;
    final reasonLabel = pagosyaBlockReasonLabel(blockReason);

    return AppSectionCard(
      title: 'Comisión de la pasarela · plataforma',
      icon: Icons.receipt_long_outlined,
      children: [
        Text(
          'La pasarela de pagos cobra su comisión sobre los cobros de la '
          'plataforma (membresías, publicación de eventos y comisiones cobradas '
          'por QR). Tasa vigente: $_rateLabel. Abrilo para ver el ciclo, la '
          'deuda y pagar.',
          style: TextStyle(color: context.textMuted, fontSize: 13, height: 1.4),
        ),
        if (blocked) ...[
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.error.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.error.withValues(alpha: 0.4)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.warning_amber_rounded,
                  color: AppColors.error,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    overdue > 0
                        ? 'Comisión de la pasarela vencida por '
                              '${formatMoney(overdue, 'BOB')}. '
                              'La pasarela bloquea nuevos QR: $reasonLabel.'
                        : 'La pasarela está bloqueando nuevos QR: $reasonLabel.',
                    style: TextStyle(
                      color: context.textOnBg,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          onPressed: busy ? null : onOpen,
          icon: const Icon(Icons.open_in_new_rounded, size: 18),
          label: const Text('Ver y pagar comisión'),
        ),
      ],
    );
  }
}
