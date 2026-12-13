import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/date_formatter.dart';
import '../../../../core/utils/theme_extensions.dart';
import '../../../../data/models/event_model.dart';
import '../event_preview_sheet.dart';
import 'timeline_indicators.dart';
import 'timeline_scale.dart';

String _hhmmAtMinute(int minute) =>
    '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';

class DayColumnBody extends StatelessWidget {
  const DayColumnBody({
    super.key,
    required this.day,
    required this.isSelected,
    required this.events,
    required this.scale,
    required this.onTap,
    this.showNowLine = false,
    this.hourLineStep = 1,
  });

  final DateTime day;
  final bool isSelected;
  final List<EventModel> events;
  final TimelineScale scale;
  final VoidCallback onTap;
  final bool showNowLine;

  /// Cada cuántas horas se dibuja una línea horizontal (1 = todas).
  final int hourLineStep;

  static const double _minSingleCardHeight = 28.0;

  @override
  Widget build(BuildContext context) {
    final dayEvents = <_EventWithRange>[];
    for (final e in events) {
      final range = DateFormatter.clampRangeToDayMinutes(
        e.startTime,
        e.endTime,
        day,
      );
      if (range != null) {
        dayEvents.add(_EventWithRange(e, range.$1, range.$2));
      }
    }
    dayEvents.sort((a, b) => a.startMin.compareTo(b.startMin));

    final clusters = <_EventCluster>[];
    for (final item in dayEvents) {
      if (clusters.isEmpty) {
        clusters.add(_EventCluster(item.startMin, item.endMin, [item]));
      } else {
        final last = clusters.last;
        if (item.startMin < last.endMin) {
          last.endMin = math.max(last.endMin, item.endMin);
          last.events.add(item);
        } else {
          clusters.add(_EventCluster(item.startMin, item.endMin, [item]));
        }
      }
    }
    for (final cluster in clusters) {
      cluster.events.sort((a, b) {
        final aCreated = a.event.createdAt ?? a.event.startTime;
        final bCreated = b.event.createdAt ?? b.event.startTime;
        final creationOrder = aCreated.compareTo(bCreated);
        return creationOrder != 0
            ? creationOrder
            : a.event.id.compareTo(b.event.id);
      });
    }

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primary.withValues(alpha: 0.06)
              : Colors.transparent,
          border: Border(
            left: BorderSide(color: context.divider.withValues(alpha: 0.4)),
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ...List.generate(scale.totalHours + 1, (i) {
              final hour = scale.startHour + i;
              final isBoundary = i == 0 || i == scale.totalHours;
              if ((!isBoundary && i % hourLineStep != 0) ||
                  !scale.shouldDrawHourBoundary(hour)) {
                return const SizedBox.shrink();
              }
              return Positioned(
                top: scale.topAt(hour),
                left: 0,
                right: 0,
                child: Divider(
                  height: 1,
                  thickness: 0.5,
                  color: context.divider.withValues(alpha: 0.4),
                ),
              );
            }),

            if (showNowLine) NowIndicator(day: day, scale: scale),

            Positioned.fill(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final blocks = <Widget>[];

                  for (
                    var clusterIndex = 0;
                    clusterIndex < clusters.length;
                    clusterIndex++
                  ) {
                    final cluster = clusters[clusterIndex];
                    final top = scale.yForMinutes(cluster.startMin);
                    final bottom = scale.yForMinutes(cluster.endMin);
                    final calculatedHeight = bottom - top;
                    final eventCount = cluster.events.length;
                    final minHeight =
                        _minSingleCardHeight * scale.zoom * eventCount;
                    final desiredHeight = math.max(calculatedHeight, minHeight);
                    final nextClusterStart = clusterIndex + 1 < clusters.length
                        ? clusters[clusterIndex + 1].startMin
                        : null;
                    final availableBeforeNext = nextClusterStart == null
                        ? double.infinity
                        : scale.yForMinutes(nextClusterStart) -
                              top -
                              4 * scale.zoom;
                    final height = math.min(desiredHeight, availableBeforeNext);

                    blocks.add(
                      Positioned(
                        top: top + 2 * scale.zoom,
                        left: 2 * scale.zoom,
                        right: 2 * scale.zoom,
                        height: math.max(1, height - 2 * scale.zoom).toDouble(),
                        child: _EventClusterCard(
                          events: cluster.events,
                          zoom: scale.zoom,
                        ),
                      ),
                    );
                  }

                  return ClipRect(child: Stack(children: blocks));
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EventWithRange {
  _EventWithRange(this.event, this.startMin, this.endMin);
  final EventModel event;
  final int startMin;
  final int endMin;
}

class _EventCluster {
  _EventCluster(this.startMin, this.endMin, this.events);
  int startMin;
  int endMin;
  final List<_EventWithRange> events;
}

class _EventClusterCard extends StatelessWidget {
  const _EventClusterCard({required this.events, required this.zoom});

  final List<_EventWithRange> events;
  final double zoom;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSizes.radiusSmall * zoom),
      child: Column(
        children: [
          for (var i = 0; i < events.length; i++) ...[
            if (i > 0) SizedBox(height: 2 * zoom),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    AppColors
                        .calendarEventColors[i %
                            AppColors.calendarEventColors.length]
                        .withValues(alpha: 0.24),
                    context.cardBg,
                  ),
                  border: Border(
                    left: BorderSide(
                      color:
                          AppColors.calendarEventColors[i %
                              AppColors.calendarEventColors.length],
                      width: 3 * zoom,
                    ),
                  ),
                ),
                child: _InnerEventRow(
                  eventRange: events[i],
                  isSingle: events.length == 1,
                  eventColor:
                      AppColors.calendarEventColors[i %
                          AppColors.calendarEventColors.length],
                  zoom: zoom,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _InnerEventRow extends StatelessWidget {
  const _InnerEventRow({
    required this.eventRange,
    required this.isSingle,
    required this.eventColor,
    required this.zoom,
  });

  final _EventWithRange eventRange;
  final bool isSingle;
  final Color eventColor;
  final double zoom;

  @override
  Widget build(BuildContext context) {
    final event = eventRange.event;
    final color = eventColor;
    final price = event.startingPrice;
    final priceLabel = price != null ? 'Bs ${price.toInt()}' : 'Gratis';
    final timeRange =
        '${_hhmmAtMinute(eventRange.startMin)} - ${_hhmmAtMinute(eventRange.endMin)}';

    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxHeight < 58 * zoom;
        final tall = constraints.maxHeight > 220 * zoom;
        return InkWell(
          onTap: () => EventPreviewSheet.show(context, event),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: (compact ? 5 : 7) * zoom,
              vertical: (compact ? 2 : 5) * zoom,
            ),
            child: compact
                ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _EventTimeRangeChip(
                        label: timeRange,
                        color: color,
                        zoom: zoom,
                        compact: true,
                      ),
                      Text(
                        event.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.textOnBg,
                          fontSize: 11 * zoom,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: tall
                        ? MainAxisAlignment.start
                        : MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          _EventTimeRangeChip(
                            label: timeRange,
                            color: color,
                            zoom: zoom,
                          ),
                          SizedBox(width: 5 * zoom),
                          if (event.organizationName.isNotEmpty)
                            Expanded(
                              child: Text(
                                event.organizationName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: color.withValues(alpha: 0.95),
                                  fontSize: 11 * zoom,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                      Text(
                        event.title,
                        maxLines: isSingle ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.textOnBg,
                          fontSize: 13 * zoom,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      if (isSingle && (event.description?.isNotEmpty ?? false))
                        Text(
                          event.description!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.textMuted,
                            fontSize: 11 * zoom,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            priceLabel,
                            style: TextStyle(
                              color: color,
                              fontSize: 11 * zoom,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 12 * zoom,
                            color: color,
                          ),
                        ],
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }
}

class _EventTimeRangeChip extends StatelessWidget {
  const _EventTimeRangeChip({
    required this.label,
    required this.color,
    required this.zoom,
    this.compact = false,
  });

  final String label;
  final Color color;
  final double zoom;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: (compact ? 4 : 5) * zoom,
        vertical: (compact ? 0 : 2) * zoom,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(AppSizes.radiusSmall * zoom),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: context.scaffoldBg,
          fontSize: (compact ? 9.5 : 10) * zoom,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
