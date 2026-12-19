import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'class_pass_model.dart';

/// Tipo de acceso que el estudiante tiene para una clase.
///
/// Sale de sus pases (`class_passes.pass_type`) y de los Pases VIP activos
/// de la academia.
enum ClassAccessKind { vip, monthly, sessions, none }

class ClassAccess {
  const ClassAccess({
    required this.kind,
    this.sessions = 0,
    this.totalSessions = 0,
    this.usedSessions = 0,
  });

  final ClassAccessKind kind;
  final int sessions;
  final int totalSessions;
  final int usedSessions;

  String get label => switch (kind) {
    ClassAccessKind.vip => 'VIP',
    ClassAccessKind.monthly =>
      totalSessions > 0 ? 'Mensual $sessions/$totalSessions' : 'Mensual',
    ClassAccessKind.sessions =>
      totalSessions > 0
          ? '$sessions/$totalSessions sesiones'
          : (sessions <= 1 ? '1 sesión' : '$sessions sesiones'),
    ClassAccessKind.none => 'Sin pase',
  };

  IconData get icon => switch (kind) {
    ClassAccessKind.vip => Icons.workspace_premium_rounded,
    ClassAccessKind.monthly => Icons.calendar_month_rounded,
    ClassAccessKind.sessions => Icons.confirmation_number_rounded,
    ClassAccessKind.none => Icons.lock_outline_rounded,
  };

  Color get color => switch (kind) {
    ClassAccessKind.vip => AppColors.warning,
    ClassAccessKind.monthly => AppColors.primary,
    ClassAccessKind.sessions => AppColors.success,
    ClassAccessKind.none => AppColors.error,
  };

  /// Resuelve el mejor acceso para una clase:
  /// VIP > mensual > pase con más sesiones > sin pase.
  static ClassAccess resolve({
    required String classId,
    required String? organizationId,
    required List<ClassPassModel> passes,
    Set<String> vipOrganizationIds = const {},
  }) {
    final classPasses = passes
        .where((p) => p.classId == classId && p.isActive)
        .toList();

    if (classPasses.any((p) => p.isVip) ||
        (organizationId != null &&
            vipOrganizationIds.contains(organizationId))) {
      return const ClassAccess(kind: ClassAccessKind.vip);
    }

    final monthlyPasses = classPasses.where((p) => p.isMonthly).toList();
    if (monthlyPasses.isNotEmpty) {
      final best = monthlyPasses.reduce(
        (a, b) => a.remainingSessions >= b.remainingSessions ? a : b,
      );
      return ClassAccess(
        kind: ClassAccessKind.monthly,
        sessions: best.remainingSessions,
        totalSessions: best.totalSessions,
        usedSessions: best.sessionsUsed,
      );
    }

    final withSessions = classPasses.where((p) => p.totalSessions > 0).toList();
    if (withSessions.isNotEmpty) {
      final best = withSessions.reduce(
        (a, b) => a.remainingSessions >= b.remainingSessions ? a : b,
      );
      return ClassAccess(
        kind: ClassAccessKind.sessions,
        sessions: best.remainingSessions,
        totalSessions: best.totalSessions,
        usedSessions: best.sessionsUsed,
      );
    }

    return const ClassAccess(kind: ClassAccessKind.none);
  }
}
