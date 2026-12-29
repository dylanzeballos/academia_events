import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';

class ClassEnrollmentException implements Exception {
  const ClassEnrollmentException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ClassEnrollmentService {
  const ClassEnrollmentService();

  // ─── Inscripción ─────────────────────────────────

  /// Llama al RPC `enroll_in_class`. Devuelve el id de la inscripción creada.
  Future<String> enrollInClass(String classId) async {
    try {
      final id = await supabase.rpc(
        'enroll_in_class',
        params: {'p_class_id': classId},
      );
      return id as String;
    } on PostgrestException catch (e) {
      throw ClassEnrollmentException(_friendlyError(e.message));
    }
  }

  /// Llama al RPC `cancel_enrollment`.
  Future<void> cancelEnrollment(String enrollmentId) async {
    try {
      await supabase.rpc(
        'cancel_enrollment',
        params: {'p_enrollment_id': enrollmentId},
      );
    } on PostgrestException catch (e) {
      throw ClassEnrollmentException(_friendlyError(e.message));
    }
  }

  // ─── Consultas de inscripciones del usuario ──────

  Future<List<Map<String, dynamic>>> fetchMyEnrollments() async {
    final userId = supabase.auth.currentUser?.id;
    if (userId == null) return [];
    try {
      return await supabase
          .from('class_enrollments')
          .select('''
            id, dance_class_id, user_id, status,
            enrolled_at, cancelled_at, created_at, updated_at,
            dance_classes(
              id, title, cover_image_url,
              organizations(id, name, logo_url)
            )
          ''')
          .eq('user_id', userId)
          .order('enrolled_at', ascending: false);
    } catch (e) {
      debugPrint('[SERVICE fetchMyEnrollments Error]: $e');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchEnrollmentsForClass(
    String classId,
  ) async {
    try {
      return await supabase
          .from('class_enrollments')
          .select('''
            id, dance_class_id, user_id, status,
            enrolled_at, cancelled_at, created_at, updated_at,
            profiles(first_name, last_name)
          ''')
          .eq('dance_class_id', classId)
          .order('enrolled_at');
    } catch (e) {
      debugPrint('[SERVICE fetchEnrollmentsForClass Error]: $e');
      return [];
    }
  }

  // ─── Asistencia ──────────────────────────────────

  /// Asistencias del usuario autenticado (estudiante).
  Future<List<Map<String, dynamic>>> fetchMyAttendance() async {
    try {
      return await supabase
          .from('attendances')
          .select('''
            id, enrollment_id, session_id, status, notes,
            recorded_by, recorded_at, created_at, updated_at,
            dance_class_sessions(
              id, dance_class_id, session_date, start_at, end_at,
              schedule_id, status, location_override, cancelled_reason,
              is_completed, created_at, updated_at
            )
          ''')
          // RLS filtra por el usuario autenticado en "Students view own attendances".
          .order('recorded_at', ascending: false);
    } catch (e) {
      debugPrint('[SERVICE fetchMyAttendance Error]: $e');
      return [];
    }
  }

  // ─── Exploración: clases publicadas de una academia ───

  Future<List<Map<String, dynamic>>> fetchPublishedClassesForOrg(
    String orgId,
  ) async {
    try {
      return await supabase
          .from('dance_classes')
          .select('''
            id, title, description, cover_image_url, status, capacity,
            price, price_monthly, currency, dance_category_id,
            dance_categories!dance_classes_dance_category_id_fkey(name),
            organizations(name, logo_url),
            timezone, organization_id, instructor_id,
            profiles(first_name, last_name)
          ''')
          .eq('organization_id', orgId)
          .eq('status', 'published')
          .order('title');
    } catch (e) {
      debugPrint('[SERVICE fetchPublishedClassesForOrg Error]: $e');
      return [];
    }
  }

  // ─── Exploración: academias con clases publicadas ───

  /// Academias activas que tienen al menos una clase publicada.
  Future<List<Map<String, dynamic>>> fetchOrganizationsWithPublishedClasses({
    int limit = 20,
  }) async {
    try {
      final membership = await supabase.rpc(
        'organizations_with_active_membership',
      );
      final membershipOrgIds = (membership as List)
          .map((id) => id.toString())
          .toList();
      if (membershipOrgIds.isEmpty) return [];

      final response = await supabase
          .from('organizations')
          .select('''
            id, name, logo_url, description,
            dance_classes!inner(id, status)
          ''')
          .inFilter('id', membershipOrgIds)
          .eq('is_active', true)
          .eq('dance_classes.status', 'published')
          .limit(limit);

      final data = (response as List).cast<Map<String, dynamic>>();
      final seen = <String>{};
      final orgs = <Map<String, dynamic>>[];
      for (final row in data) {
        final orgId = row['id'] as String;
        if (seen.contains(orgId)) continue;
        seen.add(orgId);
        row['logo_url'] = _publicLogoUrl(row['logo_url'] as String?);
        orgs.add(row);
      }
      return orgs;
    } catch (e) {
      debugPrint('[SERVICE fetchOrganizationsWithPublishedClasses Error]: $e');
      rethrow;
    }
  }

  // ─── Helpers ─────────────────────────────────────

  static String? _publicLogoUrl(String? path) {
    if (path == null || path.trim().isEmpty) return null;
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    return supabase.storage.from('organization-logos').getPublicUrl(path);
  }

  String _friendlyError(String message) {
    final msg = message.toLowerCase();
    if (msg.contains('no existe') || msg.contains('not found')) {
      return 'La clase o inscripción no existe.';
    }
    if (msg.contains('no está publicada') ||
        msg.contains('not published') ||
        msg.contains('está llena') ||
        msg.contains('full')) {
      return message;
    }
    if (msg.contains('ya estás inscrito') || msg.contains('already enrolled')) {
      return 'Ya estás inscrito en esta clase.';
    }
    if (msg.contains('permiso') ||
        msg.contains('permission') ||
        msg.contains('row-level security')) {
      return 'No tienes permiso para realizar esta acción.';
    }
    return 'No se pudo completar la operación. Intenta de nuevo.';
  }
}
