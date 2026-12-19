part of 'seat_picker_widget.dart';

class _SeatPickerWidgetState extends State<SeatPickerWidget> {
  static const double _unit = 22.0;
  static const double _pad = 3.0;

  final TransformationController _ctrl = TransformationController();
  late _Geometry _geo;
  Size? _fittedViewport;

  @override
  void initState() {
    super.initState();
    _geo = _Geometry.of(widget.seats, widget.layout, _pad);
  }

  @override
  void didUpdateWidget(covariant SeatPickerWidget old) {
    super.didUpdateWidget(old);
    if (widget.seats.isNotEmpty && !identical(old.seats, widget.seats)) {
      _geo = _Geometry.of(widget.seats, widget.layout, _pad);
    }
    if (old.seats.length != widget.seats.length) {
      _fittedViewport = null;
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _scheduleFit(Size viewport, Size content) {
    if (_fittedViewport == viewport) return;
    _fittedViewport = viewport;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final s = math
          .min(viewport.width / content.width, viewport.height / content.height)
          .clamp(0.2, 1.8)
          .toDouble();
      final dx = (viewport.width - content.width * s) / 2;
      final dy = (viewport.height - content.height * s) / 2;
      _ctrl.value = Matrix4.diagonal3Values(s, s, 1)
        ..setTranslationRaw(dx, dy, 0);
    });
  }

  void _onTap(Offset local) {
    final p = _geo.toUnits(local, _unit);
    SeatModel? best;
    double bestD = 0.6 * 0.6;
    for (final s in widget.seats) {
      if (!s.isSelectable) continue;
      final dx = s.x - p.dx;
      final dy = s.y - p.dy;
      final d = dx * dx + dy * dy;
      if (d < bestD) {
        bestD = d;
        best = s;
      }
    }
    if (best != null) widget.onSeatToggle(best);
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.seats.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'No hay butacas configuradas para este evento',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      );
    }

    final selectedIds = widget.selectedSeats.map((s) => s.id).toSet();
    final total = widget.selectedSeats.fold<double>(0, (a, s) => a + s.price);
    final content = Size(
      math.max(300.0, _geo.w * _unit),
      math.max(200.0, _geo.h * _unit),
    );
    final left = widget.timeLeft;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF030A1A), Color(0xFF071938), Color(0xFF020712)],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Column(
        children: [
          const SizedBox(height: 12),
          Row(
            children: [
              const SizedBox(width: 80),
              const Expanded(
                child: Text(
                  'Elige tu butaca',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              SizedBox(
                width: 80,
                child: left == null
                    ? null
                    : Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: left.inSeconds <= 60
                                ? const Color(0xFFEF4444)
                                : const Color(0xFFE50914),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            _fmt(left),
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                _scheduleFit(Size(c.maxWidth, c.maxHeight), content);
                return InteractiveViewer(
                  transformationController: _ctrl,
                  constrained: false,
                  minScale: 0.2,
                  maxScale: 4.0,
                  boundaryMargin: const EdgeInsets.all(200),
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTapUp: (d) => _onTap(d.localPosition),
                    child: CustomPaint(
                      size: content,
                      painter: _SeatMapPainter(
                        seats: widget.seats,
                        selectedIds: selectedIds,
                        layout: widget.layout,
                        geo: _geo,
                        unit: _unit,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          _legend(),
          _summary(total),
        ],
      ),
    );
  }
}
