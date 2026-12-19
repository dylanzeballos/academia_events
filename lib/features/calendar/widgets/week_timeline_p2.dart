part of 'week_timeline.dart';

class _NowIndicator extends StatelessWidget {
  const _NowIndicator({
    required this.startHour,
    required this.endHour,
    required this.date,
    required this.pixelPerHour,
  });

  final int startHour;
  final int endHour;
  final DateTime date;
  final double pixelPerHour;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    // Solo mostrar si la fecha del timeline es hoy
    if (now.year != date.year ||
        now.month != date.month ||
        now.day != date.day) {
      return const SizedBox.shrink();
    }

    final minutes = DateFormatter.minutesFromMidnight(now);
    final timelineStart = startHour * 60;
    final timelineEnd = endHour * 60;

    if (minutes < timelineStart || minutes > timelineEnd) {
      return const SizedBox.shrink();
    }

    final top = (minutes - timelineStart) * pixelPerHour / 60;

    return Positioned(
      top: top,
      left: 0,
      right: 0,
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.red,
            ),
          ),
          Expanded(child: Container(height: 1.5, color: Colors.red)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// Estado vacío
// ─────────────────────────────────────────────
class _EmptyDay extends StatelessWidget {
  const _EmptyDay({required this.date});
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.calendar_today_outlined,
            size: 56,
            color: Colors.grey,
          ),
          const SizedBox(height: 16),
          Text(
            'Sin eventos el ${DateFormatter.fullDate(date)}',
            style: const TextStyle(color: Colors.grey, fontSize: 14),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
