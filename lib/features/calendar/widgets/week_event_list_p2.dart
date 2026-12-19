part of 'week_event_list.dart';

class _WeekEventListTile extends StatelessWidget {
  const _WeekEventListTile({required this.event, this.isArchived = false});

  final EventModel event;
  final bool isArchived;

  @override
  Widget build(BuildContext context) {
    final accent = isArchived
        ? context.textMuted
        : AppColors.colorForOrganization(event.organizationId);

    final genres = event.danceCategoryNames.isNotEmpty
        ? event.danceCategoryNames.take(2).join(' · ')
        : event.categoryName;
    final location =
        event.location?.locationName ??
        event.location?.city?.name ??
        event.location?.municipality?.name;

    return Opacity(
      opacity: isArchived ? 0.78 : 1.0,
      child: Card(
        margin: EdgeInsets.zero,
        color: context.cardBg,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          side: BorderSide(
            color: isArchived
                ? context.divider.withValues(alpha: 0.4)
                : context.divider,
          ),
        ),
        child: InkWell(
          onTap: () => context.push('${AppRoutes.eventDetail}/${event.id}'),
          child: SizedBox(
            height: 144,
            child: Row(
              children: [
                SizedBox(
                  width: 112,
                  height: double.infinity,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      event.coverImageUrl != null &&
                              event.coverImageUrl!.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: event.coverImageUrl!,
                              fit: BoxFit.cover,
                              errorWidget: (_, _, _) =>
                                  _EventImageFallback(accent: accent),
                            )
                          : _EventImageFallback(accent: accent),
                      if (isArchived)
                        Container(
                          color: Colors.black.withValues(alpha: 0.28),
                          alignment: Alignment.topLeft,
                          padding: const EdgeInsets.all(6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.75),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'CONCLUIDO',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 10, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          event.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.textOnBg,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        if (event.organizationName.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            event.organizationName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: accent,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const Spacer(),
                        _EventInfoLine(
                          icon: Icons.calendar_today_outlined,
                          text: DateFormatter.fullDate(event.startTime),
                        ),
                        const SizedBox(height: 3),
                        _EventInfoLine(
                          icon: Icons.schedule_outlined,
                          text: DateFormatter.timeRange(
                            event.startTime,
                            event.endTime,
                          ),
                        ),
                        if (location != null && location.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          _EventInfoLine(
                            icon: Icons.location_on_outlined,
                            text: location,
                          ),
                        ],
                        if (genres != null && genres.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            genres,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: context.textOnBg.withValues(alpha: 0.62),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Icon(Icons.chevron_right, color: accent),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EventInfoLine extends StatelessWidget {
  const _EventInfoLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: Colors.grey[500]),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.textOnBg.withValues(alpha: 0.72),
              fontSize: 11,
            ),
          ),
        ),
      ],
    );
  }
}

class _EventImageFallback extends StatelessWidget {
  const _EventImageFallback({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: accent.withValues(alpha: 0.22),
      child: Center(child: Icon(Icons.event_rounded, size: 38, color: accent)),
    );
  }
}
