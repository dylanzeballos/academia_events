/// Plan VIP configurado por una academia
/// (espejo del RPC `quote_vip_membership`).
class VipPlanModel {
  const VipPlanModel({
    required this.planId,
    required this.organizationId,
    required this.name,
    this.description,
    required this.price,
    this.sessionsCount = 0,
    required this.currency,
    required this.includesAllClasses,
    this.categoryIds = const [],
    this.classCount = 0,
    this.classes = const [],
  });

  final String planId;
  final String organizationId;
  final String name;
  final String? description;
  final double price;
  final int sessionsCount;
  final String currency;
  final bool includesAllClasses;
  final List<String> categoryIds;
  final int classCount;
  final List<VipPlanClass> classes;

  factory VipPlanModel.fromJson(Map<String, dynamic> json) {
    final rawClasses = (json['classes'] as List?) ?? const [];
    final rawPrice = json['price'] ?? json['price_monthly'];
    return VipPlanModel(
      planId: json['plan_id'] as String,
      organizationId: json['organization_id'] as String,
      name: (json['name'] as String?) ?? 'Pase VIP',
      description: json['description'] as String?,
      price: (rawPrice as num?)?.toDouble() ?? 0,
      sessionsCount: (json['sessions_count'] as num?)?.toInt() ?? 0,
      currency: (json['currency'] as String?)?.trim() ?? 'BOB',
      includesAllClasses: json['includes_all_classes'] as bool? ?? true,
      categoryIds: ((json['category_ids'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
      classCount: (json['class_count'] as num?)?.toInt() ?? 0,
      classes: rawClasses
          .whereType<Map>()
          .map((e) => VipPlanClass.fromJson(Map<String, dynamic>.from(e)))
          .toList(),
    );
  }
}

class VipPlanClass {
  const VipPlanClass({
    required this.id,
    required this.title,
    this.pricePerSession = 0,
    this.priceMonthly = 0,
    this.categoryId,
  });

  final String id;
  final String title;
  final double pricePerSession;
  final double priceMonthly;
  final String? categoryId;

  factory VipPlanClass.fromJson(Map<String, dynamic> json) {
    return VipPlanClass(
      id: json['id'] as String,
      title: (json['title'] as String?) ?? 'Clase',
      pricePerSession: (json['price_per_session'] as num?)?.toDouble() ?? 0,
      priceMonthly: (json['price_monthly'] as num?)?.toDouble() ?? 0,
      categoryId: json['category_id'] as String?,
    );
  }
}

/// Pase VIP del usuario (espejo de `fetch_my_vip_memberships`).
class VipMembershipModel {
  const VipMembershipModel({
    required this.id,
    required this.organizationId,
    required this.organizationName,
    required this.status,
    required this.price,
    required this.currency,
    required this.startsAt,
    required this.endsAt,
    this.planName,
    this.sessionsTotal = 0,
    this.sessionsUsed = 0,
    this.sessionsRemaining = 0,
  });

  final String id;
  final String organizationId;
  final String organizationName;
  final String status;
  final double price;
  final String currency;
  final DateTime startsAt;
  final DateTime endsAt;
  final String? planName;
  final int sessionsTotal;
  final int sessionsUsed;
  final int sessionsRemaining;

  bool get isActive => status == 'active' && !endsAt.isBefore(DateTime.now());

  factory VipMembershipModel.fromJson(Map<String, dynamic> json) {
    return VipMembershipModel(
      id: json['id'] as String,
      organizationId: json['organization_id'] as String,
      organizationName: (json['organization_name'] as String?) ?? '',
      status: (json['status'] as String?) ?? 'active',
      price: (json['price'] as num?)?.toDouble() ?? 0,
      currency: (json['currency'] as String?)?.trim() ?? 'BOB',
      startsAt: DateTime.parse(json['starts_at'] as String).toLocal(),
      endsAt: DateTime.parse(json['ends_at'] as String).toLocal(),
      planName: json['plan_name'] as String?,
      sessionsTotal: (json['classes_total'] as num?)?.toInt() ?? 0,
      sessionsUsed: (json['classes_used'] as num?)?.toInt() ?? 0,
      sessionsRemaining: (json['classes_remaining'] as num?)?.toInt() ?? 0,
    );
  }
}
