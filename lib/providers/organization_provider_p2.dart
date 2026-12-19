part of 'organization_provider.dart';

class OrganizationActivityItem {
  const OrganizationActivityItem({
    required this.type,
    required this.userName,
    required this.actionText,
    required this.occurredAt,
  });

  // 'attendance' | 'enrollment' | 'ticket_order' | 'instructor'
  final String type;
  final String userName;
  final String actionText;
  final DateTime occurredAt;

  factory OrganizationActivityItem.fromJson(Map<String, dynamic> json) {
    return OrganizationActivityItem(
      type: (json['activity_type'] as String?) ?? 'enrollment',
      userName: (json['user_name'] as String?)?.trim().isNotEmpty == true
          ? (json['user_name'] as String).trim()
          : 'Usuario',
      actionText: (json['action_text'] as String?) ?? '',
      occurredAt:
          DateTime.tryParse(json['occurred_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
    );
  }
}

final organizationRecentActivityProvider =
    FutureProvider.family<List<OrganizationActivityItem>, String>((
      ref,
      orgId,
    ) async {
      final res = await sb.Supabase.instance.client.rpc(
        'get_organization_recent_activity',
        params: {'p_org_id': orgId, 'p_limit': 10},
      );

      final list = (res as List? ?? []);
      return list
          .take(10)
          .map(
            (e) => OrganizationActivityItem.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    });
