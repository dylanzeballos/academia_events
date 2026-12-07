import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/date_formatter.dart';
import '../../../data/models/event_model.dart';
import 'column/day_column_body.dart';
import 'column/timeline_indicators.dart';
import 'column/timeline_labels.dart';
import 'column/timeline_scale.dart';
import 'week_day_header.dart';

(int, int) _effectiveHourRange(
  List<DateTime> weekDays,
  List<EventModel> events,
  int requestedStart,
  int requestedEnd,
) {
  if (weekDays.length == 1) {
    return (requestedStart, requestedEnd);
  }
  var minHour = 24;
  var maxHour = 0;
  var hasEvents = false;
  for (final event in events) {
    for (final day in weekDays) {
      final range = DateFormatter.clampRangeToDayMinutes(
        event.startTime,
        event.endTime,
        day,
      );
      if (range == null) continue;
      hasEvents = true;
      final (startMin, endMin) = range;
      final startHour = startMin ~/ 60;
      final endHour = (endMin / 60).ceil();
      if (startHour < minHour) minHour = startHour;
      if (endHour > maxHour) maxHour = endHour;
    }
  }
  if (!hasEvents) {
    return (requestedStart, requestedEnd);
  }

  final start = minHour.clamp(0, 23);
  final end = maxHour.clamp(1, 24);
  return (start.toInt(), end.toInt());
}

const double _timelineLabelWidth = 44.0;
// Ancho mínimo para que las cards conserven una tipografía legible en móvil.
// El resto de los días queda disponible con desplazamiento horizontal.
const double _minDayColumnWidth = 120.0;
const int _longEventThresholdMinutes = 6 * 60;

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
    this.startHour = 0,
    this.endHour = 24,
  });

  final List<DateTime> weekDays;
  final List<EventModel> events;
  final DateTime selectedDay;
  final double heightPerHour;
  final ValueChanged<DateTime> onDaySelected;
  final bool autoScrollToEarliest;
  final bool showNowLine;
  final bool showDayStrip;
  final int startHour;
  final int endHour;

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
  static const double _minZoom = 0.7;
  static const double _maxZoom = 4;
  double _lastColWidth = 0;
  double _lastGridWidth = 0;
  List<DateTime> _lastRenderedDays = const [];

  /// Zoom máximo que deja todo el contenido dentro del alto disponible.
  double _fitZoom = _maxZoom;

  final Map<int, Offset> _points = {};
  double? _lastSpacing;

  void _onPointerDown(PointerDownEvent event) {
    _points[event.pointer] = event.position;
    _lastSpacing = null;
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (!_points.containsKey(event.pointer)) return;
    _points[event.pointer] = event.position;

    if (_points.length < 2) {
      _lastSpacing = null;
      return;
    }

    final ps = _points.values.take(2).toList();
    final spacing = (ps[0] - ps[1]).distance;
    final previous = _lastSpacing;
    _lastSpacing = spacing;

    if (previous == null || previous <= 0 || spacing <= 0) return;

    final maxAllowed = math.min(_maxZoom, _fitZoom);
    final minAllowed = math.min(_minZoom, maxAllowed);
    final target = (_zoom * spacing / previous).clamp(minAllowed, maxAllowed);

    if (target != _zoom) {
      setState(() => _zoom = target);
    }
  }

  void _onPointerUp(PointerUpEvent event) {
    _points.remove(event.pointer);
    _lastSpacing = null;
  }

  void _onPointerCancel(PointerCancelEvent event) {
    _points.remove(event.pointer);
    _lastSpacing = null;
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _hScrollController.dispose();
    _hStripScrollController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _hScrollController.addListener(_syncHorizontal);
    _hStripScrollController.addListener(_syncHorizontal);
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshRightEdge());
    if (widget.autoScrollToEarliest) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToEarliest());
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToSelectedDay());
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

  @override
  void didUpdateWidget(covariant WeekColumns oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.weekDays.isEmpty || widget.weekDays.isEmpty) return;
    final dayChanged = !_isSameDay(oldWidget.selectedDay, widget.selectedDay);
    if (dayChanged && widget.autoScrollToEarliest) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToEarliest());
    }
    if (dayChanged) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _scrollToSelectedDay(),
      );
    }
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshRightEdge());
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

  void _scrollToEarliest() {
    if (!_scrollController.hasClients) return;
    final day = widget.selectedDay;

    final dayEvents =
        widget.events
            .where(
              (e) => DateFormatter.rangeCoversDay(e.startTime, e.endTime, day),
            )
            .toList()
          ..sort((a, b) => a.startTime.compareTo(b.startTime));

    if (dayEvents.isEmpty) {
      _scrollController.jumpTo(0);
      return;
    }

    // No auto-scroll vertical: empezar en 0 para ver todo el día.
    _scrollController.jumpTo(0);
  }

  static bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    final dayEvents = <int, List<EventModel>>{};
    for (final day in widget.weekDays) {
      dayEvents[day.weekday] = widget.events
          .where(
            (event) => DateFormatter.rangeCoversDay(
              event.startTime,
              event.endTime,
              day,
            ),
          )
          .toList();
    }

    final (int startHour, int endHour) = _effectiveHourRange(
      widget.weekDays,
      widget.events,
      widget.startHour,
      widget.endHour,
    );

    final activeHours = <int>{};
    final longEventHours = <int>{};
    final shortEventHours = <int>{};
    for (final day in widget.weekDays) {
      for (final event in dayEvents[day.weekday] ?? const <EventModel>[]) {
        final range = DateFormatter.clampRangeToDayMinutes(
          event.startTime,
          event.endTime,
          day,
        );
        if (range == null) continue;
        final (startMin, endMin) = range;
        // Cada tramo diario se escala según su duración visible: si un evento
        // cruza medianoche y ocupa solo 3 h en esta columna, conserva esas 3 h;
        // solo se comprimen tramos largos dentro del mismo día.
        final isLong = endMin - startMin >= _longEventThresholdMinutes;
        for (var hour = startMin ~/ 60; hour * 60 < endMin; hour++) {
          activeHours.add(hour);
          if (isLong) {
            longEventHours.add(hour);
          } else {
            shortEventHours.add(hour);
          }
        }
      }
    }
    // Las horas cubiertas solo por eventos largos se agrupan para que un
    // evento de 00:00 a 21:00 no ocupe 21 horas de alto. Si hay un evento
    // corto en esa franja, esa hora conserva su altura normal.
    final compressedHours = longEventHours.difference(shortEventHours);

    final daysWithEvents = widget.weekDays
        .where(
          (day) => (dayEvents[day.weekday] ?? const <EventModel>[]).isNotEmpty,
        )
        .toList();
    final hasVisibleEvents = daysWithEvents.isNotEmpty;
    // Con eventos, la semana muestra solo los días que tienen algo agendado.
    // Si toda la semana está vacía se mantiene completa para no dejar la
    // pantalla en blanco.
    final daysToRender = hasVisibleEvents ? daysWithEvents : widget.weekDays;
    _lastRenderedDays = daysToRender;

    // Sin eventos no tiene sentido exigir columnas anchas: los 7 días entran
    // completos y el zoom no altera el alto de la grilla vacía.
    final effectiveZoom = hasVisibleEvents ? _zoom : 1.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final availableWidth = constraints.maxWidth;
        final labelWidth = _timelineLabelWidth * effectiveZoom;
        final gridWidth = availableWidth - labelWidth;
        final baseColWidth = hasVisibleEvents
            ? math.max(gridWidth / daysToRender.length, _minDayColumnWidth)
            : gridWidth / daysToRender.length;
        final colWidth = baseColWidth * effectiveZoom;
        final totalDaysWidth = colWidth * daysToRender.length;
        _lastColWidth = colWidth;
        _lastGridWidth = gridWidth;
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
                          SizedBox(width: labelWidth),
                          ...daysToRender.map((day) {
                            final eventsForDay = widget.events
                                .where(
                                  (event) => DateFormatter.rangeCoversDay(
                                    event.startTime,
                                    event.endTime,
                                    day,
                                  ),
                                )
                                .toList();
                            return SizedBox(
                              width: colWidth,
                              child: WeekDayHeader(
                                day: day,
                                isSelected: _isSameDay(day, widget.selectedDay),
                                eventCount: eventsForDay.length,
                                onTap: () => widget.onDaySelected(day),
                                zoom: effectiveZoom,
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, innerConstraints) {
                        // Alto que ocuparía el calendario a zoom 1. El zoom se
                        // limita para que nunca lo supere y el horario no
                        // desborde el alto disponible.
                        final baseScale = TimelineScale(
                          startHour: startHour,
                          endHour: endHour,
                          activeHours: activeHours,
                          compressedHours: compressedHours,
                          activePxPerHour: widget.heightPerHour,
                          availableHeight: innerConstraints.maxHeight,
                          zoom: 1,
                          collapseInactiveHours:
                              widget.weekDays.length > 1 && hasVisibleEvents,
                          centerContentIfShort: false,
                        );
                        final baseHeight = baseScale.totalHeight;
                        final fitZoom = baseHeight > 0
                            ? (innerConstraints.maxHeight / baseHeight)
                                  .clamp(0.1, _maxZoom)
                                  .toDouble()
                            : _maxZoom;
                        _fitZoom = fitZoom;
                        final layoutZoom = hasVisibleEvents
                            ? _zoom
                                  .clamp(
                                    math.min(_minZoom, fitZoom),
                                    math.min(_maxZoom, fitZoom),
                                  )
                                  .toDouble()
                            : 1.0;
                        if (hasVisibleEvents &&
                            (layoutZoom - _zoom).abs() > 0.001) {
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (mounted) setState(() => _zoom = layoutZoom);
                          });
                        }

                        final scale = TimelineScale(
                          startHour: startHour,
                          endHour: endHour,
                          activeHours: activeHours,
                          compressedHours: compressedHours,
                          activePxPerHour: widget.heightPerHour,
                          availableHeight: innerConstraints.maxHeight,
                          zoom: layoutZoom,
                          collapseInactiveHours:
                              widget.weekDays.length > 1 && hasVisibleEvents,
                          centerContentIfShort: false,
                          fillAvailableHeight: !hasVisibleEvents,
                          stretchToFill: hasVisibleEvents,
                        );

                        return SingleChildScrollView(
                          controller: _scrollController,
                          child: SizedBox(
                            height: scale.totalHeight,
                            width: availableWidth,
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                SizedBox(
                                  width: labelWidth,
                                  child: TimelineLabels(
                                    scale: scale,
                                    zoom: layoutZoom,
                                    hourStep: 3,
                                  ),
                                ),
                                Expanded(
                                  child: SingleChildScrollView(
                                    controller: _hScrollController,
                                    scrollDirection: Axis.horizontal,
                                    child: SizedBox(
                                      width: totalDaysWidth,
                                      child: Row(
                                        children: daysToRender.map((day) {
                                          final eventsForDay =
                                              widget.events
                                                  .where(
                                                    (event) =>
                                                        DateFormatter.rangeCoversDay(
                                                          event.startTime,
                                                          event.endTime,
                                                          day,
                                                        ),
                                                  )
                                                  .toList()
                                                ..sort(
                                                  (a, b) => a.startTime
                                                      .compareTo(b.startTime),
                                                );
                                          return SizedBox(
                                            width: colWidth,
                                            height: scale.totalHeight,
                                            child: DayColumnBody(
                                              day: day,
                                              isSelected: _isSameDay(
                                                day,
                                                widget.selectedDay,
                                              ),
                                              events: eventsForDay,
                                              scale: scale,
                                              showNowLine: widget.showNowLine,
                                              hourLineStep: 3,
                                              onTap: () =>
                                                  widget.onDaySelected(day),
                                            ),
                                          );
                                        }).toList(),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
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
          ],
        );
      },
    );
  }
}
