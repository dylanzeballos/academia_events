import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/event_model.dart';
import 'column/timeline_indicators.dart';
import 'event_preview_sheet.dart';
import 'week_day_header.dart';

// ── Medidas base (a zoom 1) ─────────────────────────────────────────────────
const double _hourColWidth = 54.0;

// Ancho mínimo de columna a zoom 1.
const double _minDayColumnWidth = 120.0;

/// Alto ESTÁNDAR de toda card de evento (todas miden lo mismo).
const double _cardHeight = 112.0;

/// Relleno de la celda y separación entre cards apiladas.
const double _cellPadding = 10.0;
const double _cardGap = 8.0;

/// Grosor de los bordes que separan filas y columnas.
const double _columnBorder = 2.5;
const double _rowBorder = 3.0;

/// Alto de la franja que separa dos bloques de horas no consecutivas.
const double _gapHeight = 28.0;

const double _minZoom = 0.4;
const double _maxZoom = 2.0;

/// Medidas ya escaladas por el zoom.
class _M {
  _M(this.z)
    : cardH = _cardHeight * z,
      pad = _cellPadding * z,
      gap = _cardGap * z,
      columnBorder = math.max(1.5, _columnBorder * z),
      rowBorder = math.max(1.5, _rowBorder * z),
      gapH = math.max(16.0, _gapHeight * z),
      hourW = _hourColWidth * z.clamp(0.8, 1.4).toDouble(),
      hourScale = z.clamp(0.75, 1.4).toDouble();

  final double z;
  final double cardH;
  final double pad;
  final double gap;
  final double columnBorder;
  final double rowBorder;
  final double gapH;
  final double hourW;
  final double hourScale;

  /// Tamaño de letra escalado, sin bajar de un mínimo.
  double fs(double base) => math.max(6.5, base * z);

  double get minColWidth => _minDayColumnWidth * z;

  double rowHeight(int maxCount) {
    final count = math.max(1, maxCount);
    return pad * 2 + rowBorder + count * cardH + (count - 1) * gap;
  }
}

String _hhmm(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

/// Color estable por academia (o por evento si no tiene academia).
Color _eventColor(EventModel event) {
  final key = event.organizationName.isNotEmpty
      ? event.organizationName
      : event.id.toString();
  var h = 0;
  for (final c in key.codeUnits) {
    h = (h * 31 + c) & 0x7fffffff;
  }
  final colors = AppColors.calendarEventColors;
  return colors[h % colors.length];
}

/// Un evento recortado al día que se está dibujando.
class _Slot {
  _Slot(this.event, this.startMin, this.endMin);

  final EventModel event;
  final int startMin;
  final int endMin;

  /// Fila (hora de inicio) en la que cae el evento.
  int get hour => (startMin ~/ 60).clamp(0, 23).toInt();
}

/// Horario semanal de eventos.
///
/// Solo se dibujan las horas en las que empieza algún evento. Si entre dos
/// bloques hay horas vacías se abre una franja separadora en medio. Todas las
/// cards miden lo mismo y muestran su rango "desde - hasta". Se puede hacer
/// zoom con pellizco o con los botones (+ / − / ajustar semana).
class WeekColumns extends ConsumerStatefulWidget {
  const WeekColumns({
    super.key,
    required this.weekDays,
    required this.events,
    required this.selectedDay,
    required this.heightPerHour,
    required this.onDaySelected,
    this.autoScrollToEarliest = false,
    this.showNowLine = false,
    this.showDayStrip = false,
    this.hourMarkStep = 3,
    this.startHour = 0,
    this.endHour = 24,
    this.emptyMessage = 'No hay eventos esta semana',
  });

  final List<DateTime> weekDays;
  final List<EventModel> events;
  final DateTime selectedDay;

  // Se conservan por compatibilidad con quien llama; la grilla ya no escala
  // por hora, así que no se usan.
  final double heightPerHour;
  final bool showNowLine;
  final int hourMarkStep;
  final int startHour;
  final int endHour;
  final String emptyMessage;

  final ValueChanged<DateTime> onDaySelected;
  final bool autoScrollToEarliest;
  final bool showDayStrip;

  @override
  ConsumerState<WeekColumns> createState() => _WeekColumnsState();
}

class _WeekColumnsState extends ConsumerState<WeekColumns> {
  final ScrollController _scrollController = ScrollController();
  final ScrollController _hScrollController = ScrollController();
  final ScrollController _hStripScrollController = ScrollController();
  bool _syncingHorizontal = false;
  bool _atRightEdge = true;

  double _zoom = 1;
  double _fitZoom = 1;
  final Map<int, Offset> _points = {};
  bool _pinching = false;

  // Llaves de los dos scrolls, para saber qué punto del contenido está bajo
  // los dedos (el foco del zoom).
  final GlobalKey _vKey = GlobalKey();
  final GlobalKey _hKey = GlobalKey();

  // Estado del gesto de pellizco / ancla del zoom.
  double _gStartZoom = 1;
  double _gStartSpacing = 0;
  double? _gContentY; // punto del contenido bajo el foco, al empezar el gesto
  double? _gContentX;
  double _anchorRatio = 1;
  double? _anchorLocalY; // posición actual del foco dentro de cada viewport
  double? _anchorLocalX;
  bool _anchorScheduled = false;

  double _lastColWidth = 0;
  double _lastGridWidth = 0;
  List<DateTime> _lastRenderedDays = const [];

  // ── Zoom (anclado al punto que pellizcas) ─────────────────────────────────
  RenderBox? _box(GlobalKey key) {
    final o = key.currentContext?.findRenderObject();
    return o is RenderBox && o.hasSize ? o : null;
  }

  /// Guarda qué punto del contenido está bajo [focalGlobal] (o bajo el centro
  /// de la pantalla si es null) antes de empezar a cambiar el zoom.
  void _captureAnchor(Offset? focalGlobal) {
    final vBox = _box(_vKey);
    final hBox = _box(_hKey);
    _gContentY = null;
    _gContentX = null;
    if (vBox != null && _scrollController.hasClients) {
      final ly = focalGlobal != null
          ? vBox.globalToLocal(focalGlobal).dy
          : vBox.size.height / 2;
      _gContentY = _scrollController.offset + ly;
    }
    if (hBox != null && _hScrollController.hasClients) {
      final lx = focalGlobal != null
          ? hBox.globalToLocal(focalGlobal).dx
          : hBox.size.width / 2;
      _gContentX = _hScrollController.offset + lx;
    }
    _gStartZoom = _zoom;
  }

  /// Cambia el zoom manteniendo el punto capturado bajo el foco.
  void _zoomTo(double value, Offset? focalGlobal) {
    final target = value.clamp(_minZoom, _maxZoom).toDouble();
    final vBox = _box(_vKey);
    final hBox = _box(_hKey);
    _anchorRatio = target / _gStartZoom;
    _anchorLocalY = vBox == null
        ? null
        : (focalGlobal != null
              ? vBox.globalToLocal(focalGlobal).dy
              : vBox.size.height / 2);
    _anchorLocalX = hBox == null
        ? null
        : (focalGlobal != null
              ? hBox.globalToLocal(focalGlobal).dx
              : hBox.size.width / 2);

    if ((target - _zoom).abs() >= 0.0005) {
      setState(() => _zoom = target);
    }
    if (!_anchorScheduled) {
      _anchorScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback(_applyAnchor);
    }
  }

  /// Después del re-layout, recoloca los scrolls para que el punto elegido
  /// siga bajo los dedos.
  void _applyAnchor(Duration _) {
    _anchorScheduled = false;
    if (!mounted) return;
    final cy = _gContentY;
    final ly = _anchorLocalY;
    if (cy != null && ly != null && _scrollController.hasClients) {
      final t = cy * _anchorRatio - ly;
      _scrollController.jumpTo(
        t.clamp(0.0, _scrollController.position.maxScrollExtent),
      );
    }
    final cx = _gContentX;
    final lx = _anchorLocalX;
    if (cx != null && lx != null && _hScrollController.hasClients) {
      final t = cx * _anchorRatio - lx;
      _hScrollController.jumpTo(
        t.clamp(0.0, _hScrollController.position.maxScrollExtent),
      );
    }
    _refreshRightEdge();
  }

  /// Zoom de los botones: se ancla al centro de la pantalla.
  void _zoomFromCenter(double target) {
    _captureAnchor(null);
    _zoomTo(target, null);
  }

  void _onPointerDown(PointerDownEvent event) {
    _points[event.pointer] = event.position;
    if (_points.length == 2) {
      final ps = _points.values.take(2).toList();
      _gStartSpacing = (ps[0] - ps[1]).distance;
      _captureAnchor((ps[0] + ps[1]) / 2);
      setState(() => _pinching = true);
    }
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_points.containsKey(event.pointer)) return;
    _points[event.pointer] = event.position;
    if (_points.length < 2 || _gStartSpacing <= 0) return;

    final ps = _points.values.take(2).toList();
    final spacing = (ps[0] - ps[1]).distance;
    if (spacing <= 0) return;
    _zoomTo(_gStartZoom * spacing / _gStartSpacing, (ps[0] + ps[1]) / 2);
  }

  void _endPointer(int pointer) {
    _points.remove(pointer);
    if (_points.length < 2) {
      _gStartSpacing = 0;
      if (_pinching) setState(() => _pinching = false);
    } else {
      // Quedan 2+ dedos: se reinicia el gesto con los dos primeros.
      final ps = _points.values.take(2).toList();
      _gStartSpacing = (ps[0] - ps[1]).distance;
      _captureAnchor((ps[0] + ps[1]) / 2);
    }
  }

  void _onPointerUp(PointerUpEvent event) => _endPointer(event.pointer);

  void _onPointerCancel(PointerCancelEvent event) => _endPointer(event.pointer);

  @override
  void initState() {
    super.initState();
    _hScrollController.addListener(_syncHorizontal);
    _hStripScrollController.addListener(_syncHorizontal);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshRightEdge());
    if (widget.autoScrollToEarliest) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTop());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSelectedDay());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _hScrollController.dispose();
    _hStripScrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant WeekColumns oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weekDays.isEmpty || widget.weekDays.isEmpty) return;
    final dayChanged = !_isSameDay(oldWidget.selectedDay, widget.selectedDay);
    if (dayChanged && widget.autoScrollToEarliest) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToTop());
    }
    if (dayChanged) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToSelectedDay(),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshRightEdge());
  }

  void _refreshRightEdge() {
    if (!mounted || !_hScrollController.hasClients) return;
    final maxExtent = _hScrollController.position.maxScrollExtent;
    final atRight = _hScrollController.offset >= maxExtent - 1;
    if (atRight != _atRightEdge) {
      setState(() => _atRightEdge = atRight);
    }
  }

  void _syncHorizontal() {
    if (_syncingHorizontal) return;
    if (!_hScrollController.hasClients || !_hStripScrollController.hasClients) {
      return;
    }
    _syncingHorizontal = true;
    if ((_hScrollController.offset - _hStripScrollController.offset).abs() >
        0.1) {
      _hStripScrollController.jumpTo(_hScrollController.offset);
    } else if ((_hStripScrollController.offset - _hScrollController.offset)
            .abs() >
        0.1) {
      _hScrollController.jumpTo(_hStripScrollController.offset);
    }
    _syncingHorizontal = false;

    final maxExtent = _hScrollController.position.maxScrollExtent;
    final atRight = _hScrollController.offset >= maxExtent - 1;
    if (atRight != _atRightEdge) {
      setState(() => _atRightEdge = atRight);
    }
  }

  void _scrollToSelectedDay() {
    if (!_hScrollController.hasClients || _lastColWidth <= 0) return;
    final days = _lastRenderedDays.isEmpty
        ? widget.weekDays
        : _lastRenderedDays;
    final index = days.indexWhere((day) => _isSameDay(day, widget.selectedDay));
    if (index < 0) return;

    final target = index * _lastColWidth - (_lastGridWidth - _lastColWidth) / 2;
    _hScrollController.jumpTo(
      target.clamp(0.0, _hScrollController.position.maxScrollExtent),
    );
  }

  void _scrollToTop() {
    if (!_scrollController.hasClients) return;
    _scrollController.jumpTo(0);
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  /// Eventos del día recortados a ese día, ordenados por hora de inicio.
  List<_Slot> _slotsForDay(DateTime day) {
    final slots = <_Slot>[];
    for (final event in widget.events) {
      final range = DateFormatter.clampRangeToDayMinutes(
        event.startTime,
        event.endTime,
        day,
      );
      if (range == null) continue;
      slots.add(_Slot(event, range.$1, range.$2));
    }
    slots.sort((a, b) {
      final byStart = a.startMin.compareTo(b.startMin);
      if (byStart != 0) return byStart;
      final aCreated = a.event.createdAt ?? a.event.startTime;
      final bCreated = b.event.createdAt ?? b.event.startTime;
      final creationOrder = aCreated.compareTo(bCreated);
      return creationOrder != 0
          ? creationOrder
          : a.event.id.compareTo(b.event.id);
    });
    return slots;
  }

  @override
  Widget build(BuildContext context) {
    final perDay = [for (final day in widget.weekDays) _slotsForDay(day)];

    // Con eventos, solo se muestran los días que tienen algo agendado.
    final daysWithEvents = [
      for (var i = 0; i < perDay.length; i++)
        if (perDay[i].isNotEmpty) i,
    ];
    final hasEvents = daysWithEvents.isNotEmpty;
    final dayIdx = hasEvents
        ? daysWithEvents
        : List<int>.generate(widget.weekDays.length, (i) => i);
    _lastRenderedDays = [for (final i in dayIdx) widget.weekDays[i]];

    final m = _M(hasEvents ? _zoom : 1.0);

    // Solo las horas donde empieza algún evento.
    final hourSet = <int>{};
    for (final i in dayIdx) {
      for (final slot in perDay[i]) {
        hourSet.add(slot.hour);
      }
    }
    final hours = hourSet.toList()..sort();

    // Alto de cada fila: crece con la celda más cargada de esa hora.
    final rowHeights = <double>[];
    for (final hour in hours) {
      var maxCount = 0;
      for (final i in dayIdx) {
        final count = perDay[i].where((s) => s.hour == hour).length;
        if (count > maxCount) maxCount = count;
      }
      rowHeights.add(m.rowHeight(maxCount));
    }

    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: 1.2,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final availableWidth = constraints.maxWidth;
          final gridWidth = availableWidth - m.hourW;
          // Si las columnas entran, se reparten todo el ancho; si no, se usa
          // el mínimo (que también escala con el zoom).
          final colWidth = hasEvents
              ? math.max(gridWidth / dayIdx.length, m.minColWidth)
              : gridWidth / dayIdx.length;
          final totalDaysWidth = colWidth * dayIdx.length;
          _lastColWidth = colWidth;
          _lastGridWidth = gridWidth;
          // Zoom con el que entran todos los días en el ancho de la pantalla.
          _fitZoom = hasEvents
              ? ((availableWidth - _hourColWidth) /
                        (dayIdx.length * _minDayColumnWidth))
                    .clamp(_minZoom, 1.0)
                    .toDouble()
              : 1.0;
          final showSlideHint = totalDaysWidth > gridWidth && !_atRightEdge;

          return Stack(
            children: [
              Listener(
                onPointerDown: _onPointerDown,
                onPointerMove: _onPointerMove,
                onPointerUp: _onPointerUp,
                onPointerCancel: _onPointerCancel,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.showDayStrip && widget.weekDays.length > 1)
                      SingleChildScrollView(
                        controller: _hStripScrollController,
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            SizedBox(width: m.hourW),
                            for (final i in dayIdx)
                              SizedBox(
                                width: colWidth,
                                child: WeekDayHeader(
                                  day: widget.weekDays[i],
                                  isSelected: _isSameDay(
                                    widget.weekDays[i],
                                    widget.selectedDay,
                                  ),
                                  eventCount: perDay[i].length,
                                  onTap: () =>
                                      widget.onDaySelected(widget.weekDays[i]),
                                  zoom: m.hourScale,
                                ),
                              ),
                          ],
                        ),
                      ),
                    Expanded(
                      child: !hasEvents
                          ? Center(
                              child: Text(
                                widget.emptyMessage,
                                style: TextStyle(
                                  color: context.textMuted,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            )
                          : SingleChildScrollView(
                              key: _vKey,
                              controller: _scrollController,
                              physics: _pinching
                                  ? const NeverScrollableScrollPhysics()
                                  : null,
                              padding: const EdgeInsets.only(bottom: 72),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // Columna de horas.
                                  SizedBox(
                                    width: m.hourW,
                                    child: Column(
                                      children: [
                                        for (
                                          var r = 0;
                                          r < hours.length;
                                          r++
                                        ) ...[
                                          if (r > 0 &&
                                              hours[r] - hours[r - 1] > 1)
                                            _GapBand(m: m, timeAxis: true),
                                          SizedBox(
                                            height: rowHeights[r],
                                            child: _HourLabel(
                                              m: m,
                                              hour: hours[r],
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  // Días.
                                  Expanded(
                                    child: SingleChildScrollView(
                                      key: _hKey,
                                      controller: _hScrollController,
                                      scrollDirection: Axis.horizontal,
                                      physics: _pinching
                                          ? const NeverScrollableScrollPhysics()
                                          : const BouncingScrollPhysics(),
                                      child: SizedBox(
                                        width: totalDaysWidth,
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            for (
                                              var r = 0;
                                              r < hours.length;
                                              r++
                                            ) ...[
                                              if (r > 0 &&
                                                  hours[r] - hours[r - 1] > 1)
                                                _GapBand(m: m),
                                              SizedBox(
                                                height: rowHeights[r],
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment
                                                          .stretch,
                                                  children: [
                                                    for (final i in dayIdx)
                                                      _EventCell(
                                                        m: m,
                                                        width: colWidth,
                                                        isSelected: _isSameDay(
                                                          widget.weekDays[i],
                                                          widget.selectedDay,
                                                        ),
                                                        slots: [
                                                          for (final s
                                                              in perDay[i])
                                                            if (s.hour ==
                                                                hours[r])
                                                              s,
                                                        ],
                                                        onTap: () => widget
                                                            .onDaySelected(
                                                              widget
                                                                  .weekDays[i],
                                                            ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                    ),
                  ],
                ),
              ),
              if (showSlideHint)
                Positioned(
                  top: 0,
                  bottom: 0,
                  right: 0,
                  child: RightSlideHint(visible: showSlideHint),
                ),
              if (hasEvents)
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      _ZoomButton(
                        icon: Icons.add_rounded,
                        tooltip: 'Acercar',
                        onTap: () => _zoomFromCenter(_zoom * 1.25),
                      ),
                      const SizedBox(height: 6),
                      _ZoomButton(
                        icon: Icons.remove_rounded,
                        tooltip: 'Alejar',
                        onTap: () => _zoomFromCenter(_zoom / 1.25),
                      ),
                      const SizedBox(height: 6),
                      _ZoomButton(
                        icon: Icons.fit_screen_rounded,
                        tooltip: 'Ver toda la semana',
                        onTap: () => _zoomFromCenter(_fitZoom),
                      ),
                    ],
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

/// Botón redondo chico para el zoom.
class _ZoomButton extends StatelessWidget {
  const _ZoomButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: context.cardBg,
        elevation: 3,
        shape: CircleBorder(side: BorderSide(color: context.divider)),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 36,
            height: 36,
            child: Icon(icon, size: 20, color: context.textOnBg),
          ),
        ),
      ),
    );
  }
}

/// Etiqueta de la hora de una fila.
class _HourLabel extends StatelessWidget {
  const _HourLabel({required this.m, required this.hour});

  final _M m;
  final int hour;

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: context.surfaceDeep,
        border: Border(
          right: BorderSide(color: context.divider, width: 1.6),
          bottom: BorderSide(color: context.divider, width: m.rowBorder),
        ),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '${hour.toString().padLeft(2, '0')}:00',
            style: TextStyle(
              color: context.textOnBg,
              fontSize: 10.5 * m.hourScale,
              fontWeight: FontWeight.w900,
            ),
          ),
          Text(
            '${((hour + 1) % 24).toString().padLeft(2, '0')}:00',
            style: TextStyle(
              color: context.textMuted,
              fontSize: 9.0 * m.hourScale,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Franja que se abre entre dos bloques de horas no consecutivas.
class _GapBand extends StatelessWidget {
  const _GapBand({required this.m, this.timeAxis = false});

  final _M m;
  final bool timeAxis;

  @override
  Widget build(BuildContext context) {
    final line = AppColors.primary.withValues(alpha: 0.55);
    return Container(
      height: m.gapH,
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          AppColors.primary.withValues(alpha: context.isDarkMode ? 0.18 : 0.08),
          context.cardBg,
        ),
        border: Border.symmetric(
          horizontal: BorderSide(color: line, width: 1.2),
        ),
      ),
      child: Center(
        child: timeAxis
            ? Container(
                width: 24 * m.hourScale,
                height: 3,
                decoration: BoxDecoration(
                  color: AppColors.primary,
                  borderRadius: BorderRadius.circular(2),
                ),
              )
            : Icon(
                Icons.more_horiz_rounded,
                size: 16 * m.hourScale,
                color: AppColors.primary.withValues(alpha: 0.7),
              ),
      ),
    );
  }
}

/// Celda día × hora: apila las cards de los eventos que empiezan en esa hora.
class _EventCell extends StatelessWidget {
  const _EventCell({
    required this.m,
    required this.width,
    required this.isSelected,
    required this.slots,
    required this.onTap,
  });

  final _M m;
  final double width;
  final bool isSelected;
  final List<_Slot> slots;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final separatorColor = AppColors.primary.withValues(alpha: 0.55);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        width: width,
        padding: EdgeInsets.all(m.pad),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.06)
              : Colors.transparent,
          border: Border(
            right: BorderSide(color: separatorColor, width: m.columnBorder),
            bottom: BorderSide(color: separatorColor, width: m.rowBorder),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < slots.length; i++) ...[
              if (i > 0) SizedBox(height: m.gap),
              SizedBox(
                height: m.cardH,
                child: _EventCard(m: m, slot: slots[i]),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Card de evento de tamaño estándar.
///
/// Prioridad de lo que se muestra:
///   1) la hora (siempre),
///   2) el nombre COMPLETO (siempre: la letra se achica lo necesario hasta que
///      entre entero, nunca se corta con "..."),
///   3) el precio,
///   4) la academia.
/// Lo de menor prioridad se oculta cuando no hay espacio.
class _EventCard extends StatelessWidget {
  const _EventCard({required this.m, required this.slot});

  final _M m;
  final _Slot slot;

  static const double _minTitleFs = 5.0;

  @override
  Widget build(BuildContext context) {
    final event = slot.event;
    final isCompleted = event.endTime.isBefore(DateTime.now());
    final color = isCompleted ? context.textMuted : _eventColor(event);
    final price = event.startingPrice;
    final priceLabel = price != null ? 'Bs ${price.toInt()}' : 'Gratis';
    final timeRange = '${_hhmm(slot.startMin)} - ${_hhmm(slot.endMin)}';
    final org = event.organizationName;
    final hasOrg = org.isNotEmpty;
    final radius = BorderRadius.circular(math.max(4.0, 8 * m.z));
    final scaler = MediaQuery.textScalerOf(context);

    final cardColor = isCompleted
        ? Color.alphaBlend(color.withValues(alpha: 0.12), context.cardBg)
        : Color.alphaBlend(color.withValues(alpha: 0.24), context.cardBg);

    return Material(
      color: cardColor,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: () => EventPreviewSheet.show(context, event),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final borderW = math.max(1.2, 2.5 * m.z);
            final padH = 7 * m.z;
            final padV = 5 * m.z;
            final innerW = math.max(
              10.0,
              constraints.maxWidth - 2 * padH - 2 * borderW,
            );
            final innerH = math.max(
              10.0,
              constraints.maxHeight - 2 * padV - 2 * borderW,
            );

            // Medidas de lo que va arriba y abajo del nombre.
            final chipFs = math.max(5.5, 10 * m.z);
            final chipH = chipFs * 1.3 + 3 * m.z;
            final gap = math.max(1.5, 3 * m.z);
            final orgFs = math.max(5.5, 10.5 * m.z);
            final priceFs = math.max(5.5, 11 * m.z);
            final arrowSize = math.max(8.0, 12 * m.z);
            final orgH = orgFs * 1.3;
            final priceH = math.max(priceFs * 1.3, arrowSize);

            double titleHeight(double fs) {
              final tp = TextPainter(
                text: TextSpan(
                  text: event.title,
                  style: TextStyle(
                    fontSize: fs,
                    fontWeight: FontWeight.w800,
                    height: 1.1,
                  ),
                ),
                textDirection: TextDirection.ltr,
                textScaler: scaler,
              )..layout(maxWidth: innerW);
              return tp.height;
            }

            final baseFs = math.max(_minTitleFs, 12.5 * m.z);

            // Elige cuántos detalles caben sin quitarle espacio al nombre.
            // 2 = precio + academia, 1 = solo precio, 0 = ninguno.
            double availFor(double detailsH) =>
                innerH - chipH - gap - detailsH - (detailsH > 0 ? gap : 0);
            final bothH = priceH + (hasOrg ? orgH : 0);
            var tier = 0;
            if (isCompleted) {
              tier = 1;
            } else if (titleHeight(baseFs) <= availFor(bothH)) {
              tier = hasOrg ? 2 : 1;
            } else if (titleHeight(baseFs) <= availFor(priceH)) {
              tier = 1;
            }
            final detailsH = isCompleted
                ? priceH
                : tier == 2
                ? bothH
                : tier == 1
                ? priceH
                : 0.0;

            // Si ni siquiera entra solo, se achica la letra del nombre.
            var titleFs = baseFs;
            final avail = availFor(detailsH);
            while (titleFs > _minTitleFs && titleHeight(titleFs) > avail) {
              titleFs -= 0.5;
            }

            return Container(
              padding: EdgeInsets.symmetric(horizontal: padH, vertical: padV),
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: isCompleted ? color.withValues(alpha: 0.55) : color,
                  width: borderW,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hora: siempre visible (si no entra a lo ancho, se achica).
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: _TimeChip(
                      m: m,
                      label: timeRange,
                      color: color,
                      fontSize: chipFs,
                      foregroundColor: isCompleted
                          ? context.cardBg
                          : context.scaffoldBg,
                    ),
                  ),
                  SizedBox(height: gap),
                  // Nombre: siempre completo.
                  Expanded(
                    child: Align(
                      alignment: Alignment.topLeft,
                      child: Text(
                        event.title,
                        softWrap: true,
                        style: TextStyle(
                          color: isCompleted
                              ? context.textMuted
                              : context.textOnBg,
                          fontSize: titleFs,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                    ),
                  ),
                  if (isCompleted) ...[
                    SizedBox(height: gap),
                    Text(
                      'Concluido',
                      style: TextStyle(
                        color: context.textMuted,
                        fontSize: priceFs,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ] else if (tier >= 1) ...[
                    SizedBox(height: gap),
                    if (tier == 2)
                      Text(
                        org,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: color.withValues(alpha: 0.95),
                          fontSize: orgFs,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          priceLabel,
                          style: TextStyle(
                            color: color,
                            fontSize: priceFs,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_rounded,
                          size: arrowSize,
                          color: color,
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}

class _TimeChip extends StatelessWidget {
  const _TimeChip({
    required this.m,
    required this.label,
    required this.color,
    required this.fontSize,
    required this.foregroundColor,
  });

  final _M m;
  final String label;
  final Color color;
  final double fontSize;
  final Color foregroundColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 5 * m.z, vertical: 1.5 * m.z),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        style: TextStyle(
          color: foregroundColor,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
