part of 'day_column_body.dart';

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
