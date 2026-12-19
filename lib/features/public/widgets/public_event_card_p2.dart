part of 'public_event_card.dart';

class _PlaceholderBanner extends StatelessWidget {
  const _PlaceholderBanner({required this.color});
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: color.withValues(alpha: 0.18),
      child: Center(child: Icon(Icons.image_outlined, color: color, size: 40)),
    );
  }
}
