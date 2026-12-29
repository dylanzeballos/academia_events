import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/config/supabase_config.dart';

class DanceClassException implements Exception {
  const DanceClassException(this.message);
  final String message;
  @override
  String toString() => message;
}

class DanceClassService {
  const DanceClassService();

  // ─── Classes CRUD ────────────────────────────────

  Future<List<Map<String, dynamic>>> fetchOrganizationClasses(
    String organizationId,
  ) async {
    try {
      final rows = await supabase
          .from('dance_classes')
          .select('''
            id, title, organization_id, slug,
            description, cover_image_url,
            status, capacity, price, price_monthly, currency,
            dance_category_id,
            dance_categories!dance_classes_dance_category_id_fkey(name),
            organizations(name, logo_url),
            start_at, end_at, timezone,
            instructor_id,
            profiles:instructor_id(first_name, last_name)
          ''')
          .eq('organization_id', organizationId)
          .order('created_at', ascending: false);

      if (rows.isEmpty) return rows;

      // Conteo de inscritos por clase
      final classIds = rows.map((c) => c['id'] as String).toList();
      final enrollments = await supabase
          .from('class_enrollments')
          .select('dance_class_id')
          .inFilter('dance_class_id', classIds)
          .inFilter('status', ['pending', 'approved', 'active']);

      final countByClass = <String, int>{};
      for (final e in enrollments) {
        final id = e['dance_class_id'] as String;
        countByClass[id] = (countByClass[id] ?? 0) + 1;
      }

      return [
        for (final row in rows)
          {...row, 'enrolled_count': countByClass[row['id']] ?? 0},
      ];
    } catch (e, st) {
      debugPrint('❌ [SERVICE fetchOrganizationClasses Error]: $e\n$st');
      return [];
    }
  }

  Future<Map<String, dynamic>?> fetchClass(String classId) async {
    try {
      return await supabase
          .from('dance_classes')
          .select('''
            id, title, organization_id, slug,
            description, cover_image_url,
            status, capacity, price, price_monthly, currency,
            dance_category_id,
            dance_categories!dance_classes_dance_category_id_fkey(name),
            organizations(name, logo_url),
            start_at, end_at, timezone,
            instructor_id,
            profiles:instructor_id(first_name, last_name)
          ''')
          .eq('id', classId)
          .maybeSingle();
    } catch (e, st) {
      debugPrint('❌ [SERVICE fetchClass Error]: $e\n$st');
      return null;
    }
  }

  Future<Map<String, dynamic>> createClass(Map<String, dynamic> data) async {
    try {
      return await supabase
          .from('dance_classes')
          .insert(data)
          .select()
          .single();
    } on PostgrestException catch (e) {
      debugPrint('❌ [SERVICE createClass PostgrestException]: ${e.message}');
      throw DanceClassException(_friendlyError(e.message));
    } catch (e) {
      debugPrint('❌ [SERVICE createClass Error]: $e');
      rethrow;
    }
  }

  Future<void> updateClass(String id, Map<String, dynamic> data) async {
    try {
      await supabase.from('dance_classes').update(data).eq('id', id);
    } on PostgrestException catch (e) {
      throw DanceClassException(_friendlyError(e.message));
    }
  }

  Future<void> deleteClass(String id) async {
    try {
      final enrollments = await supabase
          .from('class_enrollments')
          .select('id')
          .eq('dance_class_id', id)
          .inFilter('status', ['pending', 'approved', 'active'])
          .limit(1);
      if (enrollments.isNotEmpty) {
        throw const DanceClassException(
          'No se puede eliminar la clase porque tiene estudiantes inscritos.',
        );
      }
      await supabase.from('dance_classes').delete().eq('id', id);
    } on PostgrestException catch (e) {
      debugPrint('❌ [SERVICE deleteClass PostgrestException]: ${e.message}');
      throw DanceClassException(_friendlyError(e.message));
    }
  }

  // ─── Schedules CRUD ──────────────────────────────

  Future<List<Map<String, dynamic>>> fetchClassSchedules(String classId) async {
    try {
      final rows = await supabase
          .from('dance_class_schedules')
          .select('''
            id, dance_class_id, day_of_week,
            start_time, end_time,
            instructor_id,
            start_date, end_date,
            location_override, is_active,
            created_at, updated_at,
            profiles:instructor_id(first_name, last_name)
          ''')
          .eq('dance_class_id', classId)
          .order('day_of_week');

      return (rows as List).cast<Map<String, dynamic>>();
    } catch (e, st) {
      debugPrint('❌ [SERVICE fetchClassSchedules Error]: $e\n$st');
      return [];
    }
  }

  Future<Map<String, dynamic>> createSchedule(Map<String, dynamic> data) async {
    try {
      return await supabase
          .from('dance_class_schedules')
          .insert(data)
          .select()
          .single();
    } on PostgrestException catch (e) {
      debugPrint('❌ [SERVICE createSchedule PostgrestException]: ${e.message}');
      if (e.code == '23505') {
        throw const DanceClassException('Ya existe un horario para ese día.');
      }
      throw DanceClassException(_friendlyError(e.message));
    } catch (e) {
      debugPrint('❌ [SERVICE createSchedule Error]: $e');
      rethrow;
    }
  }

  Future<void> updateSchedule(String id, Map<String, dynamic> data) async {
    try {
      await supabase.from('dance_class_schedules').update(data).eq('id', id);
    } on PostgrestException catch (e) {
      throw DanceClassException(_friendlyError(e.message));
    }
  }

  Future<void> deleteSchedule(String id) async {
    await supabase.from('dance_class_schedules').delete().eq('id', id);
  }

  // ─── Sessions CRUD ───────────────────────────────

  Future<List<Map<String, dynamic>>> fetchClassSessions(String classId) async {
    try {
      return await supabase
          .from('dance_class_sessions')
          .select('*')
          .eq('dance_class_id', classId)
          .order('session_date', ascending: false);
    } catch (e, st) {
      debugPrint('❌ [SERVICE fetchClassSessions Error]: $e\n$st');
      return [];
    }
  }

  /// Página de sesiones de una clase.
  ///
  /// [upcomingOnly] filtra las pasadas y ordena por la próxima; [pastOnly]
  /// filtra las futuras y ordena de la más reciente a la más vieja. Sin
  /// filtros devuelve todas, de la más reciente a la más vieja. Devuelve como
  /// máximo [limit] + 1 filas para que el llamador detecte si hay más.
  Future<List<Map<String, dynamic>>> fetchClassSessionsPage(
    String classId, {
    required int limit,
    int offset = 0,
    bool upcomingOnly = false,
    bool pastOnly = false,
  }) async {
    try {
      var query = supabase
          .from('dance_class_sessions')
          .select('*')
          .eq('dance_class_id', classId);

      final now = DateTime.now().toUtc().toIso8601String();
      if (upcomingOnly) {
        query = query.gte('start_at', now);
      } else if (pastOnly) {
        query = query.lt('start_at', now);
      }

      return await query
          .order('start_at', ascending: upcomingOnly)
          .range(offset, offset + limit);
    } catch (e, st) {
      debugPrint('? [SERVICE fetchClassSessionsPage Error]: $e\n$st');
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> fetchUpcomingSessions(
    String classId,
  ) async {
    try {
      return await supabase
          .from('dance_class_sessions')
          .select('*')
          .eq('dance_class_id', classId)
          .eq('status', 'scheduled')
          .gte('session_date', DateTime.now().toIso8601String().split('T')[0])
          .order('session_date')
          .limit(10);
    } catch (e, st) {
      debugPrint('❌ [SERVICE fetchUpcomingSessions Error]: $e\n$st');
      return [];
    }
  }

  /// Próxima sesión programada de toda la academia (una sola fila).
  ///
  /// Se usa como vista previa en el panel: listar cinco no aporta nada.
  Future<Map<String, dynamic>?> fetchNextOrgSession(
    String organizationId,
  ) async {
    try {
      final now = DateTime.now().toUtc().toIso8601String();
      final rows = await supabase
          .from('dance_class_sessions')
          .select('''
            id, session_date, start_at, end_at, status,
            dance_classes!inner(id, title, organization_id)
          ''')
          .eq('dance_classes.organization_id', organizationId)
          .eq('dance_classes.status', 'published')
          .eq('status', 'scheduled')
          .gte('start_at', now)
          .order('start_at')
          .limit(1);

      if (rows.isEmpty) return null;
      return rows.first;
    } catch (e, st) {
      debugPrint('❌ [SERVICE fetchNextOrgSession Error]: $e\n$st');
      return null;
    }
  }

  Future<void> createSessionsBatch(List<Map<String, dynamic>> sessions) async {
    try {
      await supabase.from('dance_class_sessions').insert(sessions);
    } on PostgrestException catch (e) {
      throw DanceClassException(_friendlyError(e.message));
    }
  }

  Future<void> cancelSession({
    required String sessionId,
    String? reason,
  }) async {
    try {
      await supabase
          .from('dance_class_sessions')
          .update({'status': 'cancelled', 'cancelled_reason': reason})
          .eq('id', sessionId);
    } on PostgrestException catch (e) {
      throw DanceClassException(_friendlyError(e.message));
    }
  }

  Future<void> completeSession(String sessionId) async {
    try {
      await supabase
          .from('dance_class_sessions')
          .update({'status': 'completed', 'is_completed': true})
          .eq('id', sessionId);
    } on PostgrestException catch (e) {
      throw DanceClassException(_friendlyError(e.message));
    }
  }

  Future<void> updateSessionLocation({
    required String sessionId,
    required Map<String, dynamic> location,
  }) async {
    try {
      await supabase
          .from('dance_class_sessions')
          .update({'location_override': location})
          .eq('id', sessionId);
    } on PostgrestException catch (e) {
      throw DanceClassException(_friendlyError(e.message));
    }
  }

  Future<void> rescheduleSession({
    required String sessionId,
    required DateTime newStartAt,
    required DateTime newEndAt,
  }) async {
    try {
      await supabase
          .from('dance_class_sessions')
          .update({
            'start_at': newStartAt.toUtc().toIso8601String(),
            'end_at': newEndAt.toUtc().toIso8601String(),
            'status': 'rescheduled',
          })
          .eq('id', sessionId);
    } on PostgrestException catch (e) {
      throw DanceClassException(_friendlyError(e.message));
    }
  }

  // ─── Sessions generation ─────────────────────────

  Future<void> generateSessions({
    required String classId,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    final schedules = await fetchClassSchedules(classId);
    if (schedules.isEmpty) return;

    final sessions = <Map<String, dynamic>>[];
    final classData = await fetchClass(classId);
    if (classData == null) return;

    for (final schedule in schedules) {
      if (schedule['is_active'] != true) continue;

      final dayOfWeek = schedule['day_of_week'] as int;
      final startTimeStr = schedule['start_time'] as String;
      final endTimeStr = schedule['end_time'] as String;
      final scheduleId = schedule['id'] as String;
      final locationOverride = schedule['location_override'];

      final startParts = startTimeStr.split(':');
      final endParts = endTimeStr.split(':');
      final startHour = int.parse(startParts[0]);
      final startMinute = int.parse(startParts[1]);
      final endHour = int.parse(endParts[0]);
      final endMinute = int.parse(endParts[1]);

      DateTime rangeStart = startDate;
      DateTime rangeEnd = endDate;
      if (schedule['start_date'] != null) {
        final s = parsedDate(schedule['start_date'] as String?);
        if (s != null && s.isAfter(rangeStart)) rangeStart = s;
      }
      if (schedule['end_date'] != null) {
        final e = parsedDate(schedule['end_date'] as String?);
        if (e != null && e.isBefore(rangeEnd)) rangeEnd = e;
      }
      if (rangeStart.isAfter(rangeEnd)) continue;

      var current = DateTime(rangeStart.year, rangeStart.month, rangeStart.day);
      final effectiveEnd = DateTime(
        rangeEnd.year,
        rangeEnd.month,
        rangeEnd.day,
      );
      while (!current.isAfter(effectiveEnd)) {
        final scheduleWeekday = dayOfWeek == 0 ? 7 : dayOfWeek;
        if (current.weekday == scheduleWeekday) {
          final sessionStart = DateTime(
            current.year,
            current.month,
            current.day,
            startHour,
            startMinute,
          );
          final sessionEnd = DateTime(
            current.year,
            current.month,
            current.day,
            endHour,
            endMinute,
          );

          sessions.add({
            'dance_class_id': classId,
            'schedule_id': scheduleId,
            'session_date': current.toIso8601String().split('T')[0],
            'start_at': sessionStart.toUtc().toIso8601String(),
            'end_at': sessionEnd.toUtc().toIso8601String(),
            'status': 'scheduled',
            'location_override': locationOverride,
          });
        }
        current = current.add(const Duration(days: 1));
      }
    }

    if (sessions.isEmpty) return;

    final existingRows = await supabase
        .from('dance_class_sessions')
        .select('schedule_id, session_date')
        .eq('dance_class_id', classId);
    final existingKeys = <String>{
      for (final row in existingRows)
        '${row['schedule_id']}|${row['session_date']}',
    };
    final toInsert = sessions
        .where(
          (s) => !existingKeys.contains(
            '${s['schedule_id']}|${s['session_date']}',
          ),
        )
        .toList();

    if (toInsert.isNotEmpty) {
      await createSessionsBatch(toInsert);
    }
  }

  Future<void> clearUpcomingSessionsForSchedule(String scheduleId) async {
    final today = DateTime.now().toIso8601String().split('T')[0];
    await supabase
        .from('dance_class_sessions')
        .delete()
        .eq('schedule_id', scheduleId)
        .gte('session_date', today);
  }

  static DateTime? parsedDate(String? value) {
    if (value == null) return null;
    return DateTime.tryParse(value);
  }

  // ─── Org stats ───────────────────────────────────

  Future<Map<String, int>> fetchOrgStats(String organizationId) async {
    try {
      final classesResult = await supabase
          .from('dance_classes')
          .select('id, status')
          .eq('organization_id', organizationId);

      final activeClasses = classesResult
          .where((c) => c['status'] == 'published')
          .length;

      final now = DateTime.now();
      final today = now.toIso8601String().split('T')[0];

      final publishedClassIds = classesResult
          .where((danceClass) => danceClass['status'] == 'published')
          .map((danceClass) => danceClass['id'] as String)
          .toList();
      int todaySessions = 0;

      if (publishedClassIds.isNotEmpty) {
        final schedulesResult = await supabase
            .from('dance_class_schedules')
            .select('start_date, end_date')
            .inFilter('dance_class_id', publishedClassIds)
            .eq('day_of_week', now.weekday % 7)
            .eq('is_active', true);

        todaySessions = schedulesResult.where((schedule) {
          final startDate = schedule['start_date'] as String?;
          final endDate = schedule['end_date'] as String?;
          return (startDate == null || startDate.compareTo(today) <= 0) &&
              (endDate == null || endDate.compareTo(today) >= 0);
        }).length;
      }

      final membersResult = await supabase
          .from('organization_members')
          .select('id')
          .eq('organization_id', organizationId)
          .eq('is_active', true);

      return {
        'totalClasses': classesResult.length,
        'activeClasses': activeClasses,
        'todaySessions': todaySessions,
        'totalMembers': membersResult.length,
      };
    } catch (e, st) {
      debugPrint('❌ [SERVICE fetchOrgStats Error]: $e\n$st');
      return {
        'totalClasses': 0,
        'activeClasses': 0,
        'todaySessions': 0,
        'totalMembers': 0,
      };
    }
  }

  // ─── Instructors ─────────────────────────────────

  Future<List<Map<String, dynamic>>> fetchOrgInstructors(
    String organizationId,
  ) async {
    try {
      return await supabase
          .from('organization_members')
          .select('''
            id, user_id, role,
            profiles(first_name, last_name, phone_number, profile_image_url)
          ''')
          .eq('organization_id', organizationId)
          .eq('role', 'instructor')
          .eq('is_active', true)
          .order('created_at');
    } catch (e, st) {
      debugPrint('❌ [SERVICE fetchOrgInstructors Error]: $e\n$st');
      return [];
    }
  }

  // ─── Helpers ─────────────────────────────────────

  String _friendlyError(String message) {
    final msg = message.toLowerCase();
    if (msg.contains('membres') || msg.contains('suscripci')) {
      return 'Se requiere una membresía/suscripción activa para crear o publicar clases.';
    }
    if (msg.contains('pago de publicación')) {
      return 'Se requiere el pago de publicación para publicar la clase.';
    }
    if (msg.contains('no tienes permiso') ||
        msg.contains('no tienes permiso') ||
        msg.contains('permission denied') ||
        msg.contains('row-level security')) {
      return 'No tienes permiso para realizar esta acción.';
    }
    if (msg.contains('duplicate key') || msg.contains('unique constraint')) {
      return 'Ya existe un registro con esos datos.';
    }
    return 'Error al guardar. Intenta de nuevo.';
  }
}
