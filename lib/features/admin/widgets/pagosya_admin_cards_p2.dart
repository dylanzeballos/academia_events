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
  });

  final bool busy;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    return AppSectionCard(
      title: 'Comisión PagosYa · plataforma',
      icon: Icons.receipt_long_outlined,
      children: [
        Text(
          'PagosYa cobra su comisión por los cobros de membresías y '
          'publicación de eventos sobre la cuenta de la plataforma. Abrilo '
          'para ver el ciclo, la deuda y pagar.',
          style: TextStyle(color: context.textMuted, fontSize: 13, height: 1.4),
        ),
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
