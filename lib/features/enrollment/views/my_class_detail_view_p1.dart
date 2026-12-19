part of 'my_class_detail_view.dart';

class MyClassDetailView extends ConsumerStatefulWidget {
  const MyClassDetailView({super.key, this.enrollmentId});

  final String? enrollmentId;

  @override
  ConsumerState<MyClassDetailView> createState() => _MyClassDetailViewState();
}

class _MyClassDetailViewState extends ConsumerState<MyClassDetailView> {
  static const int _pageSize = 15;
  int _sessionsLimit = _pageSize;

  @override
  void initState() {
    super.initState();
    final id = widget.enrollmentId;
    if (id != null && id.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(selectedEnrolledClassIdProvider.notifier).select(id);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final enrollmentAsync = ref.watch(selectedMyEnrollmentProvider);
    final attendanceAsync = ref.watch(enrolledClassAttendanceProvider);

    return Scaffold(
      backgroundColor: context.scaffoldBg,
      appBar: AppBar(
        backgroundColor: context.cardBg,
        elevation: 0,
        title: Text(
          'Mi clase',
          style: TextStyle(
            color: context.textOnBg,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: enrollmentAsync.when(
        loading: () => const LoadingIndicator(),
        error: (e, _) => Center(
          child: Text(
            friendlyError(e),
            style: TextStyle(color: context.textMuted),
          ),
        ),
        data: (enrollment) {
          if (enrollment == null) {
            return Center(
              child: Text(
                'Inscripción no encontrada.',
                style: TextStyle(color: context.textMuted),
              ),
            );
          }
          final sessionsAsync = ref.watch(
            classSessionsPageProvider((
              classId: enrollment.danceClassId,
              limit: _sessionsLimit,
              upcomingOnly: true,
              pastOnly: false,
            )),
          );

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              _Header(enrollment: enrollment),
              const SizedBox(height: 16),
              _PassSection(enrollment: enrollment),
              const SizedBox(height: 24),
              const _SectionTitle(
                icon: Icons.event_available,
                title: 'Próximas sesiones',
              ),
              const SizedBox(height: 8),
              sessionsAsync.when(
                loading: () => const LoadingIndicator(),
                error: (e, _) => Text(
                  friendlyError(e),
                  style: TextStyle(color: context.textMuted),
                ),
                data: (page) {
                  final sessions = page.sessions;
                  if (sessions.isEmpty) {
                    return Text(
                      'No hay sesiones próximas programadas.',
                      style: TextStyle(color: context.textMuted, fontSize: 14),
                    );
                  }
                  final attendanceBySession = <String, AttendanceModel>{
                    for (final a
                        in attendanceAsync.value ?? const <AttendanceModel>[])
                      a.sessionId: a,
                  };
                  return Column(
                    children: [
                      for (final s in sessions)
                        _SessionTile(
                          session: s,
                          attendance: attendanceBySession[s.id],
                        ),
                      if (page.hasMore)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: OutlinedButton.icon(
                            icon: const Icon(
                              Icons.expand_more_rounded,
                              size: 18,
                            ),
                            label: const Text('Ver más sesiones'),
                            onPressed: () =>
                                setState(() => _sessionsLimit += _pageSize),
                          ),
                        ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              _PastSessionsSection(
                enrollment: enrollment,
                attendance: attendanceAsync.value ?? const <AttendanceModel>[],
              ),
              const SizedBox(height: 24),
              _CancelButton(enrollment: enrollment),
            ],
          );
        },
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.enrollment});

  final ClassEnrollmentModel enrollment;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          enrollment.classTitle ?? 'Clase',
          style: TextStyle(
            color: context.textOnBg,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        if (enrollment.organizationName != null) ...[
          const SizedBox(height: 6),
          Text(
            enrollment.organizationName!,
            style: TextStyle(color: context.textMuted, fontSize: 14),
          ),
        ],
        if (enrollment.instructorName != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              Icon(Icons.person_outline, size: 14, color: context.textMuted),
              const SizedBox(width: 6),
              Text(
                enrollment.instructorName!,
                style: TextStyle(color: context.textMuted, fontSize: 13),
              ),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: enrollment.isCancelled
                ? AppColors.error.withValues(alpha: 0.15)
                : AppColors.success.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(AppSizes.radiusSmall),
            border: Border.all(
              color: enrollment.isCancelled
                  ? AppColors.error.withValues(alpha: 0.3)
                  : AppColors.success.withValues(alpha: 0.3),
            ),
          ),
          child: Text(
            enrollment.statusDisplayName,
            style: TextStyle(
              color: enrollment.isCancelled
                  ? AppColors.error
                  : AppColors.success,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _PassSection extends ConsumerWidget {
  const _PassSection({required this.enrollment});

  final ClassEnrollmentModel enrollment;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!enrollment.isActive) return const SizedBox.shrink();

    final passesAsync = ref.watch(myClassPassesProvider);
    return passesAsync.when(
      loading: () => const SizedBox(
        height: 80,
        child: Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
      ),
      error: (_, _) => const SizedBox.shrink(),
      data: (passes) {
        final activePasses = passes
            .where((p) => p.enrollmentId == enrollment.id && p.isActive)
            .toList();
        final activePass = activePasses.firstOrNull;

        if (activePass != null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _ActivePassCard(pass: activePass),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: context.textOnBg,
                  side: BorderSide(color: context.divider),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
                  ),
                ),
                onPressed: () => showModalBottomSheet(
                  context: context,
                  backgroundColor: context.cardBg,
                  shape: const RoundedRectangleBorder(
                    borderRadius: BorderRadius.vertical(
                      top: Radius.circular(AppSizes.radiusLarge),
                    ),
                  ),
                  isScrollControlled: true,
                  builder: (_) =>
                      ClassPassPurchaseSheet(enrollment: enrollment),
                ),
                icon: const Icon(Icons.add_card),
                label: const Text('Comprar más sesiones o pase mensual'),
              ),
            ],
          );
        }
        return FilledButton.tonalIcon(
          style: FilledButton.styleFrom(
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
            foregroundColor: AppColors.primary,
            padding: const EdgeInsets.symmetric(vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppSizes.radiusMedium),
            ),
          ),
          onPressed: () => showModalBottomSheet(
            context: context,
            backgroundColor: context.cardBg,
            shape: const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppSizes.radiusLarge),
              ),
            ),
            isScrollControlled: true,
            builder: (_) => ClassPassPurchaseSheet(enrollment: enrollment),
          ),
          icon: const Icon(Icons.add_card),
          label: const Text(
            'Comprar pase',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
        );
      },
    );
  }
}
