part of 'week_calendar_view.dart';

class _EventAgendaInfoRow extends StatelessWidget {
  const _EventAgendaInfoRow({
    required this.icon,
    required this.text,
    this.strong = false,
    this.textColor,
  });

  final IconData icon;
  final String text;

  /// Resalta la fila (se usa para la hora).
  final bool strong;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 14,
          color: strong ? context.textOnBg : context.textMuted,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color:
                  textColor ??
                  (strong
                      ? context.textOnBg
                      : context.textOnBg.withValues(alpha: 0.72)),
              fontSize: 11.5,
              fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

class _EventAgendaImageFallback extends StatelessWidget {
  const _EventAgendaImageFallback({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color.withValues(alpha: 0.22),
      child: Center(child: Icon(Icons.event_rounded, size: 38, color: color)),
    );
  }
}
