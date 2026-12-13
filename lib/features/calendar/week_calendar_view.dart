// lib/features/calendar/week_calendar_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/event_model.dart';
import '../../../data/models/public_event_data.dart';
import '../../../providers/events_provider.dart';
import '../../../providers/public_events_provider.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../../../shared/widgets/schedule/schedule_view_toggle.dart';
import '../public/widgets/event_filters_bar.dart';
import '../public/widgets/event_search_bar.dart';
import 'widgets/academy_carousel.dart';
import 'widgets/event_preview_sheet.dart';
import 'widgets/week_column.dart';

enum _ScheduleView { agenda, week }

/// Horario semanal con una agenda tipo feed y una grilla semanal opcional.
class WeekCalendarView extends ConsumerStatefulWidget {
  const WeekCalendarView({super.key});

  @override
  ConsumerState<WeekCalendarView> createState() => _WeekCalendarViewState();
}

class _WeekCalendarViewState extends ConsumerState<WeekCalendarView> {
  _ScheduleView _view = _ScheduleView.week;
  bool _searchOpen = false;

  void _selectDay(DateTime day) {
    final date = DateTime(day.year, day.month, day.day);
    ref.read(selectedDayProvider.notifier).setDay(date);
    ref.read(selectedWeekProvider.notifier).setWeek(date);
  }

  void _shiftWeek(int delta) {
    final currentWeek = ref.read(selectedWeekProvider);
    final nextWeek = currentWeek.add(Duration(days: 7 * delta));
    ref.read(selectedWeekProvider.notifier).setWeek(nextWeek);

    final days = DateFormatter.weekDays(nextWeek);
    final currentDay = ref.read(selectedDayProvider);
    // `weekDays` empieza en domingo y `DateTime.weekday` va de 1 (lunes) a
    // 7 (domingo): el índice correcto es weekday % 7.
    final index = (currentDay.weekday % 7).clamp(0, days.length - 1);
    ref.read(selectedDayProvider.notifier).setDay(days[index]);
  }

  void _goToday() {
    final now = DateTime.now();
    ref.read(selectedWeekProvider.notifier).setWeek(now);
    ref.read(selectedDayProvider.notifier).setDay(now);
  }

  Future<void> _refresh() async {
    ref.invalidate(weekEventsProvider);
    ref.invalidate(timelineEventsProvider);
    ref.invalidate(dayEventsProvider);
    ref.invalidate(organizationsWithEventsProvider);
    try {
      await ref.read(
        _view == _ScheduleView.agenda
            ? timelineEventsProvider.future
            : weekEventsProvider.future,
      );
    } catch (_) {
      // El error se muestra en la vista.
    }
  }

  @override
  Widget build(BuildContext context) {
    final selectedDay = ref.watch(selectedDayProvider);
    final selectedWeek = ref.watch(selectedWeekProvider);
    final eventsAsync = _view == _ScheduleView.week
        ? ref.watch(weekEventsProvider)
        : ref.watch(timelineEventsProvider);
    final filters = ref.watch(eventFiltersProvider);
    final weekDays = DateFormatter.weekDays(selectedWeek);
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final isCurrentWeek = DateUtils.isSameDay(
      DateFormatter.startOfWeek(selectedWeek),
      DateFormatter.startOfWeek(now),
    );
    final visibleWeekDays = isCurrentWeek
        ? weekDays
              .where(
                (day) =>
                    !DateTime(day.year, day.month, day.day).isBefore(today),
              )
              .toList()
        : weekDays;

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      body: SafeArea(
        child: Column(
          children: [
            _header(context, selectedWeek),
            if (_view == _ScheduleView.week) _weekNavigator(context, weekDays),
            const _AcademyStrip(),
            const EventFiltersBar(),
            Divider(height: 1, color: context.divider),
            Expanded(
              child: eventsAsync.when(
                loading: () => const LoadingIndicator(),
                error: (e, _) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(AppSizes.paddingLarge),
                    child: AppErrorState(
                      message: 'No se pudo cargar el horario. $e',
                      onRetry: _refresh,
                    ),
                  ),
                ),
                data: (events) {
                  if (_view == _ScheduleView.week) {
                    return WeekColumns(
                      weekDays: visibleWeekDays,
                      events: events,
                      selectedDay: selectedDay,
                      heightPerHour: 48,
                      hourMarkStep: 6,
                      onDaySelected: _selectDay,
                      autoScrollToEarliest: true,
                      showDayStrip: true,
                      emptyMessage: isCurrentWeek
                          ? 'No hay eventos próximos esta semana'
                          : 'No hay eventos esta semana',
                    );
                  }
                  return _AgendaView(
                    events: events,
                    hasActiveFilters: filters.hasActiveFilters,
                    onRefresh: _refresh,
                    onClearFilters: () =>
                        ref.read(eventFiltersProvider.notifier).reset(),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _header(BuildContext context, DateTime selectedWeek) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 8, 0),
      child: Row(
        children: [
          Expanded(
            child: _searchOpen
                ? const EventSearchBar(
                    hintText: 'Buscar eventos, academias o estilos...',
                    compact: true,
                    autoFocus: true,
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _view == _ScheduleView.agenda ? 'Eventos' : 'Horario',
                        style: TextStyle(
                          color: context.textOnBg,
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          height: 1.1,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _view == _ScheduleView.agenda
                            ? 'Próximos y concluidos por fecha'
                            : DateFormatter.capitalize(
                                DateFormatter.monthYear(selectedWeek),
                              ),
                        style: TextStyle(
                          color: context.textMuted,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
          ),
          IconButton(
            tooltip: _searchOpen ? 'Cerrar búsqueda' : 'Buscar',
            icon: Icon(
              _searchOpen ? Icons.close_rounded : Icons.search_rounded,
            ),
            color: context.textMuted,
            onPressed: () {
              if (_searchOpen) {
                ref.read(eventFiltersProvider.notifier).setSearchQuery('');
              }
              setState(() => _searchOpen = !_searchOpen);
            },
          ),
          IconButton(
            tooltip: 'Actualizar horario',
            icon: const Icon(Icons.refresh_rounded),
            color: context.textMuted,
            onPressed: _refresh,
          ),
          if (!_searchOpen) ...[
            if (_view == _ScheduleView.week)
              TextButton(
                onPressed: _goToday,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  textStyle: const TextStyle(fontWeight: FontWeight.w700),
                ),
                child: const Text('Hoy'),
              ),
            ScheduleViewToggle(
              showingWeek: _view == _ScheduleView.week,
              onToggle: () => setState(
                () => _view = _view == _ScheduleView.week
                    ? _ScheduleView.agenda
                    : _ScheduleView.week,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _weekNavigator(BuildContext context, List<DateTime> weekDays) {
    final first = weekDays.first;
    final last = weekDays.last;
    final range = first.month == last.month
        ? '${first.day} – ${last.day} de ${DateFormatter.capitalize(DateFormatter.monthYear(first))}'
        : '${first.day} ${DateFormatter.shortMonth(first)} – '
              '${last.day} ${DateFormatter.shortMonth(last)}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 2),
      child: Row(
        children: [
          IconButton(
            tooltip: 'Semana anterior',
            icon: const Icon(Icons.chevron_left_rounded),
            color: context.textOnBg,
            onPressed: () => _shiftWeek(-1),
          ),
          Expanded(
            child: Text(
              range,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            tooltip: 'Semana siguiente',
            icon: const Icon(Icons.chevron_right_rounded),
            color: context.textOnBg,
            onPressed: () => _shiftWeek(1),
          ),
        ],
      ),
    );
  }
}

class _AcademyStrip extends ConsumerWidget {
  const _AcademyStrip();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final orgs =
        ref.watch(organizationsWithEventsProvider).value ??
        const <OrganizationWithEventCount>[];
    final filter = ref.watch(eventFiltersProvider);
    final hasMemberOrgs = orgs.any(
      (organization) => organization.hasMembership,
    );
    if (!hasMemberOrgs) return const SizedBox.shrink();

    // Al filtrar por estilo o buscar, el carrusel solo muestra academias que
    // coinciden con esos estilos o con el texto buscado.
    var memberOrgs = organizationsMatchingFilter(
      orgs,
      filter,
      onlyWithMembership: true,
    );

    // Si un evento coincide con la búsqueda o con el estilo elegido, también
    // se ofrece la academia que lo dicta aunque no lo declare en su perfil.
    if (filter.searchQuery.trim().isNotEmpty ||
        filter.danceCategoryIds.isNotEmpty) {
      final eventOrgIds =
          ref
              .watch(weekEventsProvider)
              .value
              ?.map((event) => event.organizationId)
              .toSet() ??
          const <String>{};
      final visibleIds = memberOrgs.map((org) => org.id).toSet();
      memberOrgs = [
        ...memberOrgs,
        ...orgs.where(
          (org) =>
              org.hasMembership &&
              eventOrgIds.contains(org.id) &&
              !visibleIds.contains(org.id),
        ),
      ];
    }

    if (memberOrgs.isEmpty) return const SizedBox.shrink();

    // La clave por ids reinicia el carrusel cuando cambian los filtros, así
    // las tarjetas y el avance automático quedan siempre sincronizados.
    return AcademyCarousel(
      key: ValueKey(memberOrgs.map((org) => org.id).join(',')),
      organizations: memberOrgs,
    );
  }
}

class _AgendaView extends StatefulWidget {
  const _AgendaView({
    required this.events,
    required this.hasActiveFilters,
    required this.onRefresh,
    required this.onClearFilters,
  });

  final List<EventModel> events;
  final bool hasActiveFilters;
  final Future<void> Function() onRefresh;
  final VoidCallback onClearFilters;

  @override
  State<_AgendaView> createState() => _AgendaViewState();
}

/// Cabecera de un día dentro de la lista (agrupa los eventos de ese día).
class _DayGroup {
  const _DayGroup(this.day, this.count);

  final DateTime day;
  final int count;
}

class _AgendaViewState extends State<_AgendaView> {
  bool _showCompleted = false;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final upcoming =
        widget.events.where((event) => !event.endTime.isBefore(now)).toList()
          ..sort((a, b) => a.startTime.compareTo(b.startTime));
    final completed =
        widget.events.where((event) => event.endTime.isBefore(now)).toList()
          ..sort((a, b) => b.startTime.compareTo(a.startTime));
    final visibleEvents = _showCompleted ? completed : upcoming;

    // Lista plana: cabecera de día + los eventos que empiezan ese día.
    final perDayCount = <DateTime, int>{};
    for (final event in visibleEvents) {
      final day = DateUtils.dateOnly(event.startTime);
      perDayCount[day] = (perDayCount[day] ?? 0) + 1;
    }
    final entries = <Object>[];
    DateTime? lastDay;
    for (final event in visibleEvents) {
      final day = DateUtils.dateOnly(event.startTime);
      if (lastDay == null || day != lastDay) {
        entries.add(_DayGroup(day, perDayCount[day] ?? 0));
        lastDay = day;
      }
      entries.add(event);
    }

    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: widget.onRefresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(14, 8, 14, 28),
        itemCount: visibleEvents.isEmpty ? 3 : entries.length + 2,
        itemBuilder: (context, index) {
          if (index == 0) {
            return _AgendaHeader(
              title: _showCompleted ? 'Eventos concluidos' : 'Próximos eventos',
              count: visibleEvents.length,
            );
          }
          if (index == 1) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    setState(() => _showCompleted = !_showCompleted);
                  },
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    minimumSize: const Size(0, 44),
                  ),
                  icon: Icon(
                    _showCompleted
                        ? Icons.event_available_outlined
                        : Icons.history_rounded,
                  ),
                  label: Text(
                    _showCompleted
                        ? 'Próximos eventos (${upcoming.length})'
                        : 'Eventos concluidos (${completed.length})',
                  ),
                ),
              ),
            );
          }
          if (visibleEvents.isEmpty) {
            return Padding(
              padding: const EdgeInsets.only(top: 12),
              child: AppEmptyState(
                icon: widget.hasActiveFilters
                    ? Icons.filter_alt_off_outlined
                    : Icons.event_busy_outlined,
                title: widget.hasActiveFilters
                    ? 'No hay eventos con estos filtros'
                    : _showCompleted
                    ? 'Todavía no hay eventos concluidos'
                    : 'No hay próximos eventos',
                message: widget.hasActiveFilters
                    ? 'Probá con otros filtros para encontrar eventos.'
                    : _showCompleted
                    ? 'Los eventos que finalicen aparecerán en esta lista.'
                    : 'Los eventos próximos aparecerán aquí ordenados por fecha.',
                actionLabel: widget.hasActiveFilters ? 'Limpiar filtros' : null,
                onAction: widget.hasActiveFilters
                    ? widget.onClearFilters
                    : null,
              ),
            );
          }

          final entry = entries[index - 2];
          if (entry is _DayGroup) {
            return _AgendaDayHeader(
              day: entry.day,
              count: entry.count,
              isFirst: index == 2,
            );
          }
          final event = entry as EventModel;
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _AgendaEventCard(event: event, isCompleted: _showCompleted),
          );
        },
      ),
    );
  }
}

class _AgendaHeader extends StatelessWidget {
  const _AgendaHeader({required this.title, required this.count});

  final String title;
  final int count;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            count == 1 ? '1 evento' : '$count eventos',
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

String _capitalize(String text) =>
    text.isEmpty ? text : text[0].toUpperCase() + text.substring(1);

/// Cabecera de cada día: "Hoy · Sábado 19 de diciembre" + cantidad de eventos.
class _AgendaDayHeader extends StatelessWidget {
  const _AgendaDayHeader({
    required this.day,
    required this.count,
    this.isFirst = false,
  });

  final DateTime day;
  final int count;
  final bool isFirst;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final diff = day.difference(today).inDays;
    final tag = diff == 0
        ? 'Hoy'
        : diff == 1
        ? 'Mañana'
        : diff == -1
        ? 'Ayer'
        : null;
    final label = _capitalize(DateFormat("EEEE d 'de' MMMM", 'es').format(day));

    return Padding(
      padding: EdgeInsets.fromLTRB(4, isFirst ? 6 : 16, 4, 10),
      child: Row(
        children: [
          if (tag != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                tag,
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.textOnBg,
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Text(
            count == 1 ? '1 evento' : '$count eventos',
            style: TextStyle(
              color: context.textMuted,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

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
    // cartelito "Continuá" de la imagen).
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

class _EventAgendaInfoRow extends StatelessWidget {
  const _EventAgendaInfoRow({
    required this.icon,
    required this.text,
    this.strong = false,
    this.textColor,
  });

  final IconData icon;
  final String text;

  /// Resalta la fila (se usa para la hora).
  final bool strong;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(
          icon,
          size: 14,
          color: strong ? context.textOnBg : context.textMuted,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color:
                  textColor ??
                  (strong
                      ? context.textOnBg
                      : context.textOnBg.withValues(alpha: 0.72)),
              fontSize: 11.5,
              fontWeight: strong ? FontWeight.w700 : FontWeight.w400,
            ),
          ),
        ),
      ],
    );
  }
}

class _EventAgendaImageFallback extends StatelessWidget {
  const _EventAgendaImageFallback({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: color.withValues(alpha: 0.22),
      child: Center(child: Icon(Icons.event_rounded, size: 38, color: color)),
    );
  }
}
