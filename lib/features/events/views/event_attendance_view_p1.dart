part of 'event_attendance_view.dart';

class EventAttendanceView extends ConsumerWidget {
  const EventAttendanceView({
    super.key,
    required this.eventId,
    required this.eventTitle,
  });

  final String eventId;
  final String eventTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attendanceAsync = ref.watch(eventAttendanceProvider(eventId));

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        title: Text(
          'Asistencia',
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: attendanceAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              e.toString(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.error),
            ),
          ),
        ),
        data: (data) => _EventAttendanceContent(
          data: data,
          eventId: eventId,
          eventTitle: eventTitle,
        ),
      ),
    );
  }
}

class _EventAttendanceContent extends ConsumerWidget {
  const _EventAttendanceContent({
    required this.data,
    required this.eventId,
    required this.eventTitle,
  });

  final EventAttendanceData data;
  final String eventId;
  final String eventTitle;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return RefreshIndicator(
      color: AppColors.primary,
      onRefresh: () async => ref.invalidate(eventAttendanceProvider(eventId)),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sectionTitle(context, 'Resumen'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    icon: Icons.meeting_room_outlined,
                    label: 'Capacidad',
                    value: data.capacity?.toString() ?? '—',
                    color: AppColors.secondary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.confirmation_number_outlined,
                    label: 'Vendidas',
                    value: '${data.ticketsSold}',
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _MetricCard(
                    icon: Icons.event_available_outlined,
                    label: 'Disponibles',
                    value: data.ticketsAvailable?.toString() ?? '—',
                    color: AppColors.success,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _MetricCard(
                    icon: Icons.how_to_reg_outlined,
                    label: 'Ingresados',
                    value: '${data.checkedIn}',
                    color: AppColors.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),

            _sectionTitle(context, 'Gráficos'),
            const SizedBox(height: 12),
            _chartCard(
              context,
              title: 'Vendidas vs disponibles',
              child: data.capacity != null
                  ? AttendanceDonutChart(
                      centerTop: '${data.ticketsSold}',
                      centerBottom: 'vendidas',
                      slices: [
                        AttendanceSlice(
                          value: data.ticketsSold.toDouble(),
                          color: AppColors.primary,
                          label: 'Vendidas',
                        ),
                        if ((data.ticketsAvailable ?? 0) > 0)
                          AttendanceSlice(
                            value: (data.ticketsAvailable ?? 0).toDouble(),
                            color: context.textMuted,
                            label: 'Disponibles',
                          ),
                      ],
                    )
                  : Padding(
                      padding: const EdgeInsets.symmetric(vertical: 32),
                      child: Center(
                        child: Text(
                          'El evento no tiene una capacidad definida.',
                          style: TextStyle(
                            color: context.textMuted,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
            ),
            if (data.byTicketType.isNotEmpty) ...[
              const SizedBox(height: 12),
              _chartCard(
                context,
                title: 'Por tipo de entrada',
                child: AttendanceBarChart(
                  groups: [
                    for (final t in data.byTicketType)
                      AttendanceBarGroup(
                        label: t.name,
                        values: [
                          AttendanceBarValue(
                            value: t.sold.toDouble(),
                            color: AppColors.primary,
                          ),
                          AttendanceBarValue(
                            value: t.checkedIn.toDouble(),
                            color: AppColors.success,
                          ),
                        ],
                      ),
                  ],
                  legends: const [
                    AttendanceBarLegend(
                      label: 'Vendidas',
                      color: AppColors.primary,
                    ),
                    AttendanceBarLegend(
                      label: 'Ingresaron',
                      color: AppColors.success,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),

            OutlinedButton.icon(
              onPressed: () => _export(context),
              icon: const Icon(Icons.table_chart_outlined),
              label: const Text('Exportar a Excel'),
              style: OutlinedButton.styleFrom(
                foregroundColor: context.textOnBg,
                side: BorderSide(color: context.divider),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                ),
              ),
            ),
            const SizedBox(height: 24),

            _sectionTitle(context, 'Asistentes (${data.attendees.length})'),
            const SizedBox(height: 12),
            if (data.attendees.isEmpty)
              const _EmptyBox(
                icon: Icons.person_search_outlined,
                text: 'Todavía no hay asistentes.',
              )
            else
              for (final attendee in data.attendees) ...[
                _AttendeeTile(attendee: attendee),
                const SizedBox(height: 8),
              ],
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Future<void> _export(BuildContext context) async {
    try {
      await EventAttendanceExporter.exportToExcel(data.attendees, eventTitle);
    } on AttendanceExportException catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message), backgroundColor: context.cardBg),
        );
      }
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error al exportar: $e'),
            backgroundColor: context.cardBg,
          ),
        );
      }
    }
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Text(
      text,
      style: TextStyle(
        color: context.textOnBg,
        fontSize: 18,
        fontWeight: FontWeight.w600,
      ),
    );
  }

  Widget _chartCard(
    BuildContext context, {
    required String title,
    required Widget child,
  }) {
    return Card(
      color: context.cardBg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
        side: BorderSide(color: context.divider),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: TextStyle(color: context.textMuted, fontSize: 13),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
