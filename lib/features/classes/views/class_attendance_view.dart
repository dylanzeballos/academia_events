// lib/features/classes/views/class_attendance_view.dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../core/utils/theme_extensions.dart';
import '../../../data/models/class_attendance_model.dart';
import '../../../data/services/attendance_service.dart';
import '../../../providers/attendance_provider.dart';
import '../../../providers/organization_provider.dart';
import '../../../shared/widgets/attendance_bar_chart.dart';
import '../../../shared/widgets/attendance_donut_chart.dart';
import '../../../shared/widgets/app_error_state.dart';
import '../../../shared/widgets/app_feedback.dart';
import '../../../shared/widgets/loading_indicator.dart';
import '../utils/class_attendance_exporter.dart';

part 'class_attendance_content.dart';
part 'class_attendance_sections.dart';
part 'class_attendance_tiles.dart';
part 'class_attendance_widgets.dart';

class ClassAttendanceView extends ConsumerStatefulWidget {
  const ClassAttendanceView({
    super.key,
    required this.classId,
    required this.classTitle,
  });

  final String classId;
  final String classTitle;

  @override
  ConsumerState<ClassAttendanceView> createState() =>
      _ClassAttendanceViewState();
}

class _ClassAttendanceViewState extends ConsumerState<ClassAttendanceView> {
  bool _generalScope = true;
  String? _selectedSessionId;

  @override
  Widget build(BuildContext context) {
    final attendanceAsync = ref.watch(classAttendanceProvider(widget.classId));
    final myRole = ref.watch(myOrgRoleProvider);
    final canRecordAttendance = myRole?.canRecordAttendance ?? false;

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
        error: (e, _) => AppErrorState(
          message: friendlyError(e),
          onRetry: () =>
              ref.invalidate(classAttendanceProvider(widget.classId)),
        ),
        data: (data) => _ClassAttendanceContent(
          classId: widget.classId,
          classTitle: widget.classTitle,
          data: data,
          generalScope: _generalScope,
          selectedSessionId: _selectedSessionId,
          canRecordAttendance: canRecordAttendance,
          onScopeChanged: (general) {
            setState(() => _generalScope = general);
            if (general) _selectedSessionId = null;
          },
          onSessionChanged: (sessionId) {
            setState(() => _selectedSessionId = sessionId);
          },
          onExport: () => _export(context, data),
        ),
      ),
    );
  }

  Future<void> _export(BuildContext context, ClassAttendanceData data) async {
    try {
      final sessions = [...data.sessions]
        ..sort((a, b) => a.startAt.compareTo(b.startAt));
      if (_generalScope || _selectedSessionId == null || sessions.isEmpty) {
        await ClassAttendanceExporter.exportMonthly(
          data: data,
          classTitle: widget.classTitle,
        );
      } else {
        final session = sessions.firstWhere(
          (s) => s.sessionId == _selectedSessionId,
          orElse: () => sessions.last,
        );
        await ClassAttendanceExporter.exportSession(
          data: data,
          session: session,
          classTitle: widget.classTitle,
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
}
