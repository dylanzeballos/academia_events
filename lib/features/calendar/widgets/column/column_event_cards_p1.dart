part of 'column_event_cards.dart';

String _hhmm(DateTime t) =>
    '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

class ColumnEventBlock extends StatelessWidget {
  const ColumnEventBlock({
    super.key,
    required this.event,
    this.onTap,
    this.compact = false,
  });

  final EventModel event;
  final VoidCallback? onTap;
  final bool compact;

  Color get _color => AppColors.colorForOrganization(event.organizationId);

  @override
  Widget build(BuildContext context) {
    final themeColor = _color;
    final price = event.startingPrice;
    final priceLabel = price != null ? 'Bs ${price.toInt()}' : 'Gratis';

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(
            color: themeColor.withValues(alpha: 0.55),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: themeColor.withValues(alpha: 0.12),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: EdgeInsets.all(compact ? 6 : 9),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Fila superior: Chip de Hora + Nombre de Academia ──
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: compact ? 5 : 7,
                    vertical: compact ? 2 : 3,
                  ),
                  decoration: BoxDecoration(
                    color: themeColor.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
                  ),
                  child: Text(
                    _hhmm(event.startTime),
                    style: TextStyle(
                      color: context.scaffoldBg,
                      fontSize: compact ? 9 : 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                if (event.organizationName.isNotEmpty)
                  Expanded(
                    child: Text(
                      event.organizationName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: themeColor.withValues(alpha: 0.95),
                        fontSize: compact ? 10 : 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 5),

            // ── Categoría en mayúsculas ──
            if ((event.categoryName ?? '').isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Text(
                  (event.categoryName ?? '').toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: themeColor.withValues(alpha: 0.85),
                    fontSize: compact ? 8 : 9,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.5,
                  ),
                ),
              ),

            // ── Título del evento ──
            Text(
              event.title,
              maxLines: compact ? 2 : 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.textOnBg,
                fontSize: compact ? 11 : 13,
                fontWeight: FontWeight.w800,
                height: 1.15,
              ),
            ),

            // ── Subtítulo / Descripción resumida ──
            if (!compact && (event.description?.isNotEmpty ?? false)) ...[
              const SizedBox(height: 3),
              Expanded(
                child: Text(
                  event.description!,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textMuted,
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    height: 1.15,
                  ),
                ),
              ),
            ] else
              const Spacer(),

            // ── Barra inferior: Precio + Flecha de acción ──
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  priceLabel,
                  style: TextStyle(
                    color: themeColor,
                    fontSize: compact ? 10 : 12,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                Icon(
                  Icons.arrow_forward_rounded,
                  size: compact ? 12 : 14,
                  color: themeColor,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class ClusterSummaryBlock extends StatelessWidget {
  const ClusterSummaryBlock({
    super.key,
    required this.events,
    required this.onTap,
  });

  final List<EventModel> events;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final firstColor = AppColors.colorForOrganization(
      events.first.organizationId,
    );

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Container(
        width: double.infinity,
        height: double.infinity,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: context.cardBg,
          borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
          border: Border.all(
            color: firstColor.withValues(alpha: 0.6),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: firstColor.withValues(alpha: 0.15),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Row(
          children: [
            Icon(Icons.event_note, size: 14, color: firstColor),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '${events.length} eventos',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: firstColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Icon(Icons.expand_more, size: 16, color: firstColor),
          ],
        ),
      ),
    );
  }
}
