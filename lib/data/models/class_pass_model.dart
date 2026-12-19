import '../../core/utils/display_labels.dart';

/// Pase de clase (espejo del RPC `fetch_my_class_passes`).

class ClassPassModel {
  const ClassPassModel({
    required this.id,
    required this.startsAt,
    required this.endsAt,
    required this.passStatus,
    required this.classId,
    required this.enrollmentId,
    required this.classTitle,
    this.sessionCount = 0,
    this.sessionsTotal = 0,
    this.sessionsUsed = 0,
    this.sessionsRemaining = 0,
    this.price = 0,
    this.currency = 'BOB',
    this.totalAmount = 0,
    this.passType = 'sessions',
    this.vipMembershipId,
    this.organizationName,
  });

  final String id;
  final DateTime startsAt;
  final DateTime endsAt;
  final String passStatus;
  final String classId;
  final String enrollmentId;
  final String classTitle;
  final int sessionCount;
  final int sessionsTotal;
  final int sessionsUsed;
  final int sessionsRemaining;
  final double price;
  final String currency;
  final double totalAmount;
  final String passType;
  final String? vipMembershipId;
  final String? organizationName;

  bool get isVip => passType == 'vip';
  bool get isMonthly => passType == 'monthly';

  bool get isActive => passStatus == 'active';
  bool get isExpired => passStatus == 'expired';

  int get totalSessions => sessionsTotal > 0 ? sessionsTotal : sessionCount;
  int get remainingSessions => sessionsTotal > 0
      ? sessionsRemaining
      : (totalSessions - sessionsUsed < 0 ? 0 : totalSessions - sessionsUsed);

  String get statusDisplayName => switch (passStatus) {
    'active' => 'Activo',
    'expired' => 'Expirado',
    'cancelled' => 'Cancelado',
    _ => DisplayLabels.status(passStatus),
  };

  factory ClassPassModel.fromJson(Map<String, dynamic> json) {
    final sessionCount = (json['session_count'] as int?) ?? 0;
    final sessionsTotal =
        (json['sessions_total'] as num?)?.toInt() ?? sessionCount;
    final sessionsUsed = (json['sessions_used'] as num?)?.toInt() ?? 0;
    final sessionsRemaining =
        (json['sessions_remaining'] as num?)?.toInt() ??
        (sessionsTotal - sessionsUsed < 0 ? 0 : sessionsTotal - sessionsUsed);
    return ClassPassModel(
      id: json['id'] as String,
      startsAt: DateTime.parse(json['starts_at'] as String).toLocal(),
      endsAt: DateTime.parse(json['ends_at'] as String).toLocal(),
      passStatus: json['pass_status'] as String? ?? 'active',
      classId: json['class_id'] as String,
      enrollmentId: json['enrollment_id'] as String,
      classTitle: json['class_title'] as String,
      sessionCount: sessionCount,
      sessionsTotal: sessionsTotal,
      sessionsUsed: sessionsUsed,
      sessionsRemaining: sessionsRemaining,
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] as String?)?.trim() ?? 'BOB',
      totalAmount: (json['total_amount'] as num?)?.toDouble() ?? 0,
      passType: (json['pass_type'] as String?) ?? 'sessions',
      vipMembershipId: json['vip_membership_id'] as String?,
      organizationName: json['organization_name'] as String?,
    );
  }
}
