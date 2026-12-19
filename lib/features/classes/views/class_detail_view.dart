// lib/features/classes/views/class_detail_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/class_publication_status.dart';
import '../../../data/models/dance_class_schedule_model.dart';
import '../../../data/models/dance_class_session_model.dart';
import '../../../providers/dance_class_provider.dart';
import '../../../providers/organization_provider.dart';
import '../../../shared/widgets/app_confirm_dialog.dart';
import '../../../shared/widgets/app_empty_state.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/app_section_card.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../widgets/schedule_dialog.dart';
import 'class_attendance_view.dart';

part 'class_detail_info_tab.dart';
part 'class_detail_publication.dart';
part 'class_detail_header.dart';
part 'class_detail_schedules_tab.dart';
part 'class_detail_schedule_tile.dart';
part 'class_detail_sessions_tab.dart';
part 'class_detail_session_tile.dart';

class ClassDetailView extends ConsumerStatefulWidget {
  const ClassDetailView({super.key, this.classId});

  final String? classId;

  @override
  ConsumerState<ClassDetailView> createState() => _ClassDetailViewState();
}

class _ClassDetailViewState extends ConsumerState<ClassDetailView>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 3, vsync: this);
    final id = widget.classId;
    if (id != null && id.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        ref.read(selectedClassIdProvider.notifier).select(id);
      });
    }
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _deleteClass(dynamic danceClass) async {
    final ok = await showAppConfirm(
      context,
      title: 'Eliminar clase',
      message:
          '¿Eliminar definitivamente "${danceClass.title}"? Se borrarán '
          'también sus horarios y sesiones.',
      confirmLabel: 'Eliminar',
      isDangerous: true,
      icon: Icons.delete_outline,
    );
    if (ok != true || !mounted) return;

    try {
      await ref.read(danceClassRepositoryProvider).deleteClass(danceClass.id);
      ref.read(selectedClassIdProvider.notifier).clear();
      ref.invalidate(orgClassesProvider);
      ref.invalidate(orgWeeklyScheduleEntriesProvider);
      ref.invalidate(orgStatsProvider);
      ref.invalidate(nextOrgSessionProvider);
      if (!mounted) return;
      AppFeedback.success(context, 'Clase eliminada.');
      if (Navigator.of(context).canPop()) {
        Navigator.of(context).pop(true);
      } else {
        context.go(AppRoutes.classList);
      }
    } catch (e) {
      if (mounted) AppFeedback.error(context, friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final classAsync = ref.watch(selectedClassProvider);
    final myRole = ref.watch(myOrgRoleProvider);
    final canManage = myRole?.canManageClasses ?? false;
    final canDelete = myRole?.canEditOrg ?? false;
    final canTakeAttendance = myRole?.canTakeAttendance ?? false;

    return classAsync.when(
      loading: () => const Scaffold(body: LoadingIndicator()),
      error: (e, _) => Scaffold(body: AppErrorState(message: friendlyError(e))),
      data: (danceClass) {
        if (danceClass == null) {
          return const Scaffold(
            body: Center(child: Text('Clase no encontrada')),
          );
        }

        return Scaffold(
          backgroundColor: context.scaffoldBg,
          appBar: AppBar(
            backgroundColor: context.cardBg,
            elevation: 0,
            title: Text(
              danceClass.title,
              style: TextStyle(
                color: context.textOnBg,
                fontWeight: FontWeight.w700,
                fontSize: 17,
              ),
            ),
            actions: [
              if (canTakeAttendance)
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ClassAttendanceView(
                        classId: danceClass.id,
                        classTitle: danceClass.title,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.assessment_outlined, size: 18),
                  label: const Text('Asistencia'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.primary,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              if (canTakeAttendance) const SizedBox(width: 4),
              if (canDelete)
                IconButton(
                  tooltip: 'Eliminar clase',
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppColors.error,
                  ),
                  onPressed: () => _deleteClass(danceClass),
                ),
            ],
            bottom: TabBar(
              controller: _tabCtrl,
              indicatorColor: AppColors.primary,
              indicatorSize: TabBarIndicatorSize.label,
              dividerColor: Colors.transparent,
              labelColor: AppColors.primary,
              unselectedLabelColor: context.textMuted,
              labelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
              unselectedLabelStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
              tabs: const [
                Tab(icon: Icon(Icons.info_outline, size: 18), text: 'Info'),
                Tab(
                  icon: Icon(Icons.schedule_outlined, size: 18),
                  text: 'Horarios',
                ),
                Tab(
                  icon: Icon(Icons.event_note_outlined, size: 18),
                  text: 'Sesiones',
                ),
              ],
            ),
          ),
          body: TabBarView(
            controller: _tabCtrl,
            children: [
              _InfoTab(danceClass: danceClass, canManage: canManage),
              const _SchedulesTab(),
              const _SessionsTab(),
            ],
          ),
        );
      },
    );
  }
}
