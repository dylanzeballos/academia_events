import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';
import '../models/class_attendance_model.dart';
import '../models/event_attendance_model.dart';
import '../models/vip_attendance_model.dart';

class AttendanceException implements Exception {
  const AttendanceException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Servicio de asistencia del organizador: invoca los RPCs de métricas.
/// La validación de pertenencia a la academia la hace el servidor.
class AttendanceService {
  const AttendanceService();

  Future<EventAttendanceData> fetchEventAttendance(String eventId) async {
    try {
      final result = await supabase.rpc(
        'fetch_event_attendance',
        params: {'p_event_id': eventId},
      );
      return EventAttendanceData.fromJson(
        Map<String, dynamic>.from(result as Map),
      );
    } on PostgrestException catch (e) {
      throw AttendanceException(_friendlyError(e.message));
    }
  }

  Future<ClassAttendanceData> fetchClassAttendance(String classId) async {
    try {
      final result = await supabase.rpc(
        'fetch_class_attendance',
        params: {'p_class_id': classId},
      );
      return ClassAttendanceData.fromJson(
        Map<String, dynamic>.from(result as Map),
      );
    } on PostgrestException catch (e) {
      throw AttendanceException(_friendlyError(e.message));
    }
  }

  Future<VipAttendanceData> fetchOrgVipAttendance(
    String organizationId,
    DateTime month,
  ) async {
    try {
      final result = await supabase.rpc(
        'fetch_org_vip_attendance',
        params: {
          'p_organization_id': organizationId,
          'p_month': DateTime(
            month.year,
            month.month,
            1,
          ).toIso8601String().split('T').first,
        },
      );
      return VipAttendanceData.fromJson(
        Map<String, dynamic>.from(result as Map),
      );
    } on PostgrestException catch (e) {
      throw AttendanceException(_friendlyError(e.message));
    }
  }

  /// Marca la asistencia de un estudiante a una sesión concreta.
  ///
  /// El RPC valida que el usuario sea owner/admin/instructor de la academia
  /// dueña de la clase; la app no decide permisos.
  Future<void> recordAttendance({
    required String enrollmentId,
    required String sessionId,
    required String status,
    String? notes,
  }) async {
    try {
      await supabase.rpc(
        'record_attendance',
        params: {
          'p_enrollment_id': enrollmentId,
          'p_session_id': sessionId,
          'p_status': status,
          'p_notes': notes,
        },
      );
    } on PostgrestException catch (e) {
      throw AttendanceException(_friendlyError(e.message));
    }
  }

  String _friendlyError(String message) {
    final msg = message.toLowerCase();
    if (msg.contains('no tienes permiso') ||
        msg.contains('no tienes permiso') ||
        msg.contains('permission') ||
        msg.contains('row-level security')) {
      return 'No tienes permiso para ver o registrar esta asistencia.';
    }
    if (msg.contains('inscripción no existe') ||
        msg.contains('sesión no existe') ||
        msg.contains('no existe')) {
      return 'El registro solicitado no existe.';
    }
    if (msg.contains('inscripción activa')) {
      return 'El estudiante no tiene una inscripción activa.';
    }
    if (msg.contains('estado de asistencia')) {
      return 'El estado de asistencia no es válido.';
    }
    return 'No se pudieron cargar los datos. Intenta de nuevo.';
  }
}
