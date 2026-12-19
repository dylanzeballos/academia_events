part of 'student_class_schedule_view.dart';

class _StudentAgendaHeader extends StatelessWidget {
  const _StudentAgendaHeader({required this.day, required this.count});

  final DateTime day;
  final int count;

  @override
  Widget build(BuildContext context) {
    final dayLabel = DateFormatter.capitalize(
      DateFormat('EEEE d MMMM', 'es').format(day),
    );
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              dayLabel,
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            count == 1 ? '1 clase' : '$count clases',
            style: TextStyle(
              color: context.textMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StudentClassAgendaRow extends StatelessWidget {
  const _StudentClassAgendaRow({
    required this.entry,
    required this.onTap,
    required this.showOrganization,
    this.access,
  });

  final OrgScheduleEntry entry;
  final ClassAccess? access;
  final bool showOrganization;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final danceClass = entry.danceClass;
    final schedule = entry.schedule;
    final color = genreColor(classGenre(danceClass.title));
    final location =
        schedule.locationOverride?['location_name']?.toString() ??
        schedule.locationOverride?['address_line_1']?.toString();
    final price = danceClass.price;
    final imageUrl = danceClass.coverImageUrl;
    final cardSurface = showOrganization
        ? Color.alphaBlend(
            color.withValues(alpha: context.isDarkMode ? 0.22 : 0.12),
            context.cardBg,
          )
        : Colors.transparent;
    final cardShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
      side: showOrganization
          ? BorderSide(color: color.withValues(alpha: 0.72), width: 1.6)
          : BorderSide.none,
    );

    return Semantics(
      button: true,
      label: [
        danceClass.title,
        '${schedule.startTime} a ${schedule.endTime}',
        if (danceClass.organizationName.isNotEmpty) danceClass.organizationName,
        if (access != null) access!.label,
      ].join(', '),
      child: Material(
        color: cardSurface,
        shape: cardShape,
        clipBehavior: showOrganization ? Clip.antiAlias : Clip.none,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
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
                      if (imageUrl != null && imageUrl.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: imageUrl,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) =>
                              _ClassImageFallback(accent: color),
                        )
                      else
                        _ClassImageFallback(accent: color),
                      if (access != null)
                        Positioned(
                          left: 6,
                          right: 6,
                          bottom: 6,
                          child: _AgendaMetaPill(
                            label: access!.label,
                            color: access!.color,
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 10, 9),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          danceClass.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: context.textOnBg,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                          ),
                        ),
                        if (showOrganization &&
                            danceClass.organizationName.isNotEmpty) ...[
                          const SizedBox(height: 3),
                          Text(
                            danceClass.organizationName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: color,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                        const Spacer(),
                        _ClassAgendaInfoRow(
                          icon: Icons.schedule_rounded,
                          text:
                              '${schedule.dayName} · ${hhmm(schedule.startTime)}–${hhmm(schedule.endTime)}',
                        ),
                        if (location != null && location.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          _ClassAgendaInfoRow(
                            icon: Icons.place_outlined,
                            text: location,
                          ),
                        ],
                        const SizedBox(height: 5),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                price <= 0
                                    ? 'Gratis'
                                    : 'Bs ${price.toStringAsFixed(price % 1 == 0 ? 0 : 2)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: color,
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                              color: color,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ClassAgendaInfoRow extends StatelessWidget {
  const _ClassAgendaInfoRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 13, color: context.textMuted),
        const SizedBox(width: 4),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.textOnBg.withValues(alpha: 0.72),
              fontSize: 10.5,
            ),
          ),
        ),
      ],
    );
  }
}

class _ClassImageFallback extends StatelessWidget {
  const _ClassImageFallback({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: accent.withValues(alpha: 0.22),
      child: Center(
        child: Icon(Icons.music_note_rounded, size: 38, color: accent),
      ),
    );
  }
}

class _AgendaMetaPill extends StatelessWidget {
  const _AgendaMetaPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}
