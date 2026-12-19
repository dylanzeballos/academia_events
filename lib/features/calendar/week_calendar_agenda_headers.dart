part of 'week_calendar_view.dart';

class _AgendaHeader extends StatelessWidget {
  const _AgendaHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            count == 1 ? '1 evento' : '$count eventos',
            style: TextStyle(
              color: context.textMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

String _capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// Cabecera de cada día: "Hoy · Sábado 19 de diciembre" + cantidad de eventos.
class _AgendaDayHeader extends StatelessWidget {
  const _AgendaDayHeader({
    required this.day,
    required this.count,
    this.isFirst = false,
  });

  final DateTime day;
  final int count;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final diff = day.difference(today).inDays;
    final tag = diff == 0
        ? 'Hoy'
        : diff == 1
        ? 'Mañana'
        : diff == -1
        ? 'Ayer'
        : null;
    final label = _capitalize(DateFormat("EEEE d 'de' MMMM", 'es').format(day));

    return Padding(
      padding: EdgeInsets.fromLTRB(4, isFirst ? 6 : 16, 4, 10),
      child: Row(
        children: [
          if (tag != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                tag,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            count == 1 ? '1 evento' : '$count eventos',
            style: TextStyle(
              color: context.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
