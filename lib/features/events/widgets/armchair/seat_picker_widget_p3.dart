part of 'seat_picker_widget.dart';

class _Geometry {
  final double minX, minY, w, h;
  const _Geometry(this.minX, this.minY, this.w, this.h);

  factory _Geometry.of(List<SeatModel> seats, VenueLayout layout, double pad) {
    double x0 = double.infinity, y0 = double.infinity;
    double x1 = -double.infinity, y1 = -double.infinity;
    void add(double x, double y) {
      x0 = math.min(x0, x);
      y0 = math.min(y0, y);
      x1 = math.max(x1, x);
      y1 = math.max(y1, y);
    }

    for (final s in seats) {
      add(s.x - 0.5, s.y - 0.5);
      add(s.x + 0.5, s.y + 0.5);
    }
    final st = layout.stage;
    if (st != null) {
      add(st.left, st.top);
      add(st.right, st.bottom);
    }
    for (final l in layout.labels) {
      add(l.x, l.y);
    }
    if (x0.isInfinite) return const _Geometry(0, 0, 10, 10);
    return _Geometry(
      x0 - pad,
      y0 - pad,
      (x1 - x0) + pad * 2,
      (y1 - y0) + pad * 2,
    );
  }

  Offset toPx(double x, double y, double unit) =>
      Offset((x - minX) * unit, (y - minY) * unit);

  Offset toUnits(Offset px, double unit) =>
      Offset(px.dx / unit + minX, px.dy / unit + minY);
}

class _SeatMapPainter extends CustomPainter {
  final List<SeatModel> seats;
  final Set<String> selectedIds;
  final VenueLayout layout;
  final _Geometry geo;
  final double unit;

  _SeatMapPainter({
    required this.seats,
    required this.selectedIds,
    required this.layout,
    required this.geo,
    required this.unit,
  });

  Color _color(SeatModel s) {
    if (s.status == SeatStatus.sold) return const Color(0xFFEF4444);
    if (s.status == SeatStatus.held) return const Color(0xFFF59E0B);
    if (selectedIds.contains(s.id)) return const Color(0xFF22C55E);
    return layout.sectionColors[s.section] ?? Colors.white;
  }

  void _text(
    Canvas canvas,
    String t,
    Offset center,
    double size,
    Color color, {
    bool bold = false,
  }) {
    final tp = TextPainter(
      text: TextSpan(
        text: t,
        style: TextStyle(
          color: color,
          fontSize: size,
          fontWeight: bold ? FontWeight.bold : FontWeight.w500,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, center - Offset(tp.width / 2, tp.height / 2));
  }

  @override
  void paint(Canvas canvas, Size size) {
    final st = layout.stage;
    if (st != null) {
      final r = RRect.fromRectAndRadius(
        Rect.fromPoints(
          geo.toPx(st.left, st.top, unit),
          geo.toPx(st.right, st.bottom, unit),
        ),
        const Radius.circular(8),
      );
      canvas.drawRRect(
        r,
        Paint()..color = Colors.white.withValues(alpha: 0.10),
      );
      canvas.drawRRect(
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5
          ..color = Colors.white54,
      );
      _text(
        canvas,
        layout.stageLabel,
        r.center,
        13,
        Colors.white70,
        bold: true,
      );
    }

    for (final l in layout.labels) {
      _text(
        canvas,
        l.text,
        geo.toPx(l.x, l.y, unit),
        12,
        Colors.white54,
        bold: true,
      );
    }

    final ends = <String, List<SeatModel>>{};
    for (final s in seats) {
      if (s.status == SeatStatus.blocked) continue;
      final e = ends.putIfAbsent('${s.section}|${s.row}', () => [s, s]);
      if (s.x < e[0].x) e[0] = s;
      if (s.x > e[1].x) e[1] = s;
    }
    for (final e in ends.values) {
      _text(
        canvas,
        e[0].row,
        geo.toPx(e[0].x - 1.1, e[0].y, unit),
        10,
        Colors.white60,
      );
      if (!identical(e[0], e[1])) {
        _text(
          canvas,
          e[1].row,
          geo.toPx(e[1].x + 1.1, e[1].y, unit),
          10,
          Colors.white60,
        );
      }
    }

    final paint = Paint();
    final half = unit * 0.4;
    for (final s in seats) {
      if (s.status == SeatStatus.blocked) continue;
      final c = geo.toPx(s.x, s.y, unit);
      final rect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: half * 2, height: half * 2),
        const Radius.circular(3),
      );
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.rotate(s.rotation * math.pi / 180);
      if (selectedIds.contains(s.id)) {
        canvas.drawRRect(
          rect.inflate(2),
          Paint()..color = const Color(0xFF22C55E).withValues(alpha: 0.35),
        );
      }
      paint.color = _color(s);
      canvas.drawRRect(rect, paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_SeatMapPainter old) =>
      !identical(old.seats, seats) ||
      !identical(old.layout, layout) ||
      !setEquals(old.selectedIds, selectedIds);
}
