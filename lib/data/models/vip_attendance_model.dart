/// Datos del informe VIP mensual (espejo del RPC `fetch_org_vip_attendance`).
///
/// Un estudiante es VIP si tiene un Pase VIP vigente en el mes. El informe
/// cuenta las sesiones asistidas en cualquier clase incluida en su pase.
class VipAttendanceData {
  const VipAttendanceData({
    required this.monthStart,
    required this.classes,
    required this.students,
    required this.marks,
  });

  final DateTime monthStart;
  final List<VipClass> classes;
  final List<VipStudent> students;
  final List<VipMark> marks;

  factory VipAttendanceData.fromJson(Map<String, dynamic> json) {
    return VipAttendanceData(
      monthStart:
          DateTime.tryParse(json['month_start'] as String? ?? '') ??
          DateTime.now(),
      classes: [
        for (final c in (json['classes'] as List? ?? const []))
          VipClass.fromJson(Map<String, dynamic>.from(c as Map)),
      ],
      students: [
        for (final s in (json['students'] as List? ?? const []))
          VipStudent.fromJson(Map<String, dynamic>.from(s as Map)),
      ],
      marks: [
        for (final m in (json['marks'] as List? ?? const []))
          VipMark.fromJson(Map<String, dynamic>.from(m as Map)),
      ],
    );
  }

  /// Cantidad de check-ins del estudiante en una clase incluida en su pase.
  int attendedInClass(String userId, String classId) {
    return marks
        .where((m) => m.userId == userId && m.classId == classId)
        .length;
  }
}

class VipClass {
  const VipClass({
    required this.id,
    required this.title,
    required this.price,
    required this.currency,
    required this.sessions,
  });

  final String id;
  final String title;
  final double price;
  final String currency;
  final int sessions;

  factory VipClass.fromJson(Map<String, dynamic> json) {
    return VipClass(
      id: json['id'] as String? ?? '',
      title: json['title'] as String? ?? '',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] as String?)?.trim() ?? 'BOB',
      sessions: (json['sessions'] as num?)?.toInt() ?? 0,
    );
  }
}

class VipStudent {
  const VipStudent({
    required this.userId,
    required this.firstName,
    required this.lastName,
    this.income = 0,
    this.sessionsTotal = 0,
    this.sessionsAttended = 0,
    int? sessionsRemaining,
  }) : sessionsRemaining =
           sessionsRemaining ??
           (sessionsTotal - sessionsAttended > 0
               ? sessionsTotal - sessionsAttended
               : 0);

  final String userId;
  final String firstName;
  final String lastName;

  /// Precio pagado por el Pase VIP vigente en el mes.
  final double income;

  /// Sesiones compradas con el Pase VIP.
  final int sessionsTotal;

  /// Sesiones asistidas (presente o tarde) en clases incluidas en el pase.
  final int sessionsAttended;

  /// Sesiones que todavía le quedan del pase.
  final int sessionsRemaining;

  String get fullName => '$firstName $lastName'.trim();

  factory VipStudent.fromJson(Map<String, dynamic> json) {
    final total = (json['sessions_total'] as num?)?.toInt() ?? 0;
    final attended = (json['sessions_attended'] as num?)?.toInt() ?? 0;
    final remaining = (json['sessions_remaining'] as num?)?.toInt();
    return VipStudent(
      userId: json['user_id'] as String? ?? '',
      firstName: json['first_name'] as String? ?? '',
      lastName: json['last_name'] as String? ?? '',
      income: (json['income'] as num?)?.toDouble() ?? 0,
      sessionsTotal: total,
      sessionsAttended: attended,
      sessionsRemaining:
          remaining ?? (total - attended > 0 ? total - attended : 0),
    );
  }
}

class VipMark {
  const VipMark({
    required this.userId,
    required this.classId,
    required this.recordedAt,
    this.sessionDate,
  });

  final String userId;
  final String classId;
  final DateTime? recordedAt;
  final DateTime? sessionDate;

  factory VipMark.fromJson(Map<String, dynamic> json) {
    return VipMark(
      userId: json['user_id'] as String? ?? '',
      classId: json['class_id'] as String? ?? '',
      recordedAt: json['recorded_at'] != null
          ? DateTime.tryParse(json['recorded_at'] as String)?.toLocal()
          : null,
      sessionDate: json['session_date'] != null
          ? DateTime.tryParse(json['session_date'] as String)
          : null,
    );
  }
}
