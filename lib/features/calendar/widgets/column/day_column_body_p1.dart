part of 'day_column_body.dart';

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
