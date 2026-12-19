part of 'week_calendar_view.dart';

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
                    ? 'Prueba con otros filtros para encontrar eventos.'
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
