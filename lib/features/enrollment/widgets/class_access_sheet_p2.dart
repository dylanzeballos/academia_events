part of 'class_access_sheet.dart';

class _EntrySection extends StatelessWidget {
  const _EntrySection({required this.tickets, required this.access});

  final List<ClassTicketModel> tickets;
  final ClassAccess access;

  @override
  Widget build(BuildContext context) {
    if (tickets.isEmpty) {
      return _InfoMessage(
        icon: Icons.qr_code_2,
        title: access.kind == ClassAccessKind.none
            ? 'No tienes acceso a esta clase'
            : 'Todavía no hay QR para esta clase',
        message: access.kind == ClassAccessKind.none
            ? 'Compra un pase de sesiones o el pase mensual para generar tu entrada.'
            : 'El QR de cada sesión se genera al comprar el pase y se habilita el día de la clase.',
      );
    }

    final next = tickets.first;
    final upcoming = tickets.skip(1).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _TicketQrCard(ticket: next),
        if (upcoming.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text(
            'Próximas entradas',
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          for (final ticket in upcoming.take(3))
            _UpcomingTicketRow(ticket: ticket),
        ],
      ],
    );
  }
}

class _TicketQrCard extends StatelessWidget {
  const _TicketQrCard({required this.ticket});

  final ClassTicketModel ticket;

  @override
  Widget build(BuildContext context) {
    final start = ticket.sessionStartAt.toLocal();
    final end = ticket.sessionEndAt.toLocal();
    final hasQr = ticket.canShowQr;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceHeader,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.divider),
      ),
      child: Column(
        children: [
          Text(
            '${DateFormatter.capitalize(DateFormatter.shortDay(start))} '
            '${DateFormatter.dayMonth(start)} · '
            '${DateFormatter.timeRange(start, end)}',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          if (hasQr)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: QrImageView(
                data: ticket.qrToken!,
                size: 190,
                backgroundColor: Colors.white,
              ),
            )
          else
            Container(
              height: 150,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: context.cardBg,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: context.divider,
                  style: BorderStyle.solid,
                ),
              ),
              child: Text(
                _statusMessage(ticket),
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.textMuted,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ),
          const SizedBox(height: 10),
          Text(
            hasQr
                ? 'Muestra este código al personal de la academia.'
                : 'El código se habilita el día de la sesión.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.textMuted, fontSize: 12),
          ),
        ],
      ),
    );
  }

  String _statusMessage(ClassTicketModel ticket) {
    if (ticket.isUsed) return 'Esta entrada ya se usó.';
    if (ticket.isCancelled) return 'Esta entrada fue cancelada.';
    if (ticket.isExpired) return 'Esta entrada expiró.';
    return 'El QR todavía no está activo.';
  }
}

class _UpcomingTicketRow extends StatelessWidget {
  const _UpcomingTicketRow({required this.ticket});

  final ClassTicketModel ticket;

  @override
  Widget build(BuildContext context) {
    final start = ticket.sessionStartAt.toLocal();
    final end = ticket.sessionEndAt.toLocal();
    final color = ticket.isUsed
        ? context.textMuted
        : ticket.isExpired || ticket.isCancelled
        ? AppColors.error
        : AppColors.success;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Icon(Icons.confirmation_number_outlined, size: 15, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${DateFormatter.capitalize(DateFormatter.shortDay(start))} '
              '${DateFormatter.dayMonth(start)} · '
              '${DateFormatter.timeRange(start, end)}',
              style: TextStyle(color: context.textOnBg, fontSize: 12.5),
            ),
          ),
          Text(
            ticket.statusDisplayName,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoMessage extends StatelessWidget {
  const _InfoMessage({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: context.surfaceHeader,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.divider),
      ),
      child: Column(
        children: [
          Icon(icon, size: 28, color: context.textMuted),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: context.textMuted,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }
}
