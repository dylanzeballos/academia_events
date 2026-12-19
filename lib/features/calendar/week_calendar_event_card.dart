part of 'week_calendar_view.dart';

/// Card de un evento en la lista.
///
/// La altura se adapta al contenido (nunca desborda) con un mínimo para que
/// todas se vean parejas. La imagen ocupa todo el alto del lado izquierdo.
class _AgendaEventCard extends StatelessWidget {
  const _AgendaEventCard({required this.event, required this.isCompleted});

  final EventModel event;
  final bool isCompleted;

  static const double _imageWidth = 104;
  static const double _minHeight = 148;
  static const double _padding = 12;

  String _hhmm(DateTime value) =>
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final color = AppColors.colorForOrganization(event.organizationId);
    final visualColor = isCompleted ? context.textMuted : color;
    final cardColor = isCompleted
        ? Color.alphaBlend(
            context.textMuted.withValues(alpha: 0.12),
            context.cardBg,
          )
        : context.cardBg;
    final radius = BorderRadius.circular(AppSizes.radiusMedium);

    final price = event.startingPrice;
    final priceLabel = price != null ? 'Desde Bs ${price.toInt()}' : 'Gratis';
    final location =
        event.location?.locationName ??
        event.location?.city?.name ??
        event.location?.municipality?.name ??
        event.location?.addressLine1;
    final genres = event.danceCategoryNames.isNotEmpty
        ? event.danceCategoryNames.take(2).join(' · ')
        : event.categoryName;

    // Fecha: "Sáb 19 dic 2026" o, si cruza de día, "Sáb 19 dic – Dom 20 dic 2026".
    final start = event.startTime;
    final end = event.endTime;
    final sameDay = DateUtils.isSameDay(start, end);
    final dayFmt = DateFormat('EEE d MMM', 'es');
    final dateLabel = sameDay
        ? _capitalize(DateFormat('EEE d MMM yyyy', 'es').format(start))
        : '${_capitalize(dayFmt.format(start))}'
              '${start.year == end.year ? '' : ' ${start.year}'}'
              ' – ${_capitalize(dayFmt.format(end))} ${end.year}';

    // Hora: si termina otro día se aclara con "+1 día" (reemplaza al antiguo
    // cartelito "Continúa" de la imagen).
    final extraDays = DateUtils.dateOnly(end)
        .difference(DateUtils.dateOnly(start))
        .inDays;
    final timeLabel =
        '${_hhmm(start)} – ${_hhmm(end)}'
        '${extraDays > 0 ? (extraDays == 1 ? '  (+1 día)' : '  (+$extraDays días)') : ''}';

    final monthLabel = DateFormat(
      'MMM',
      'es',
    ).format(start).replaceAll('.', '').toUpperCase();

    return Semantics(
      button: true,
      label:
          '$dateLabel, ${event.title}, ${event.organizationName}'
          '${isCompleted ? ', evento concluido' : ''}'
          '${price == null ? '' : ', desde Bs ${price.toInt()}'}',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => EventPreviewSheet.show(context, event),
          borderRadius: radius,
          child: Card(
            margin: EdgeInsets.zero,
            color: cardColor,
            clipBehavior: Clip.antiAlias,
            shape: RoundedRectangleBorder(
              borderRadius: radius,
              side: BorderSide(
                color: isCompleted
                    ? context.textMuted.withValues(alpha: 0.55)
                    : context.divider,
              ),
            ),
            child: Stack(
              children: [
                // Imagen: ocupa todo el alto de la card.
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  width: _imageWidth,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (event.coverImageUrl != null &&
                          event.coverImageUrl!.isNotEmpty)
                        CachedNetworkImage(
                          imageUrl: event.coverImageUrl!,
                          fit: BoxFit.cover,
                          errorWidget: (_, _, _) =>
                              _EventAgendaImageFallback(color: visualColor),
                        )
                      else
                        _EventAgendaImageFallback(color: visualColor),
                      if (isCompleted)
                        Positioned.fill(
                          child: ColoredBox(
                            color: context.textMuted.withValues(alpha: 0.18),
                          ),
                        ),
                      // Día y mes del evento.
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: context.scaffoldBg.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${start.day}',
                                style: TextStyle(
                                  color: isCompleted
                                      ? context.textMuted
                                      : context.textOnBg,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                monthLabel,
                                style: TextStyle(
                                  color: visualColor,
                                  fontSize: 9,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (isCompleted)
                        Positioned(
                          left: 8,
                          right: 8,
                          bottom: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(vertical: 3),
                            decoration: BoxDecoration(
                              color: context.textMuted,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              'Concluido',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: context.cardBg,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                // Contenido: define la altura de la card.
                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    _imageWidth + _padding,
                    _padding,
                    _padding,
                    _padding,
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      minHeight: _minHeight - _padding * 2,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        // Arriba: título, academia y datos.
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event.title,
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isCompleted
                                    ? context.textMuted
                                    : context.textOnBg,
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                              ),
                            ),
                            if (event.organizationName.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                event.organizationName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: visualColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            _EventAgendaInfoRow(
                              icon: Icons.calendar_today_outlined,
                              text: dateLabel,
                              textColor: isCompleted ? context.textMuted : null,
                            ),
                            const SizedBox(height: 5),
                            _EventAgendaInfoRow(
                              icon: Icons.schedule_rounded,
                              text: timeLabel,
                              strong: !isCompleted,
                              textColor: isCompleted ? context.textMuted : null,
                            ),
                            if (location != null &&
                                location.trim().isNotEmpty) ...[
                              const SizedBox(height: 5),
                              _EventAgendaInfoRow(
                                icon: Icons.place_outlined,
                                text: location,
                                textColor: isCompleted
                                    ? context.textMuted
                                    : null,
                              ),
                            ],
                            if (genres != null && genres.isNotEmpty) ...[
                              const SizedBox(height: 5),
                              _EventAgendaInfoRow(
                                icon: Icons.sell_outlined,
                                text: genres,
                                textColor: isCompleted
                                    ? context.textMuted
                                    : null,
                              ),
                            ],
                          ],
                        ),
                        // Abajo: precio, siempre al fondo de la card.
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  priceLabel,
                                  style: TextStyle(
                                    color: visualColor,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                size: 20,
                                color: context.textMuted,
                              ),
                            ],
                          ),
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
