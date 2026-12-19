part of 'organization_repository.dart';

abstract interface class IOrganizationRepository {
  Future<List<OrganizationWithRole>> fetchMyOrganizations();
  Future<OrganizationModel?> fetchOrganization(String orgId);
  Future<OrganizationViewsStats> fetchOrganizationViewsStats(String orgId);
  Future<void> recordOrganizationView(String orgId, {String source});
  Future<OrganizationModel> createOrganization({
    required String name,
    String? legalName,
    String? description,
    String? email,
    String? phoneNumber,
    String? websiteUrl,
    String? departmentId,
    String? provinceId,
    String? municipalityId,
    String? locationName,
    String? address,
    double? latitude,
    double? longitude,
  });
  Future<void> updateOrganization(String orgId, Map<String, dynamic> data);
  Future<void> deleteOrganization(String orgId);

  Future<List<String>> fetchOrganizationDanceCategoryIds(String orgId);
  Future<void> setOrganizationDanceCategories(
    String orgId,
    List<String> danceCategoryIds,
  );

  Future<List<OrganizationMemberWithProfile>> fetchMembers(String orgId);
  Future<void> addMember({
    required String orgId,
    required String userId,
    required String role,
  });
  Future<void> updateMemberRole({
    required String memberId,
    required String newRole,
  });
  Future<void> removeMember(String memberId);

  Future<void> sendInvitation({
    required String orgId,
    required String email,
    required String role,
  });
  Future<List<OrganizationInvitationModel>> fetchOrgInvitations(String orgId);
  Future<List<OrganizationInvitationModel>> fetchMyInvitations();
  Future<Map<String, dynamic>> acceptInvitation(String invitationId);
  Future<Map<String, dynamic>> declineInvitation(String invitationId);
  Future<void> cancelInvitation(String invitationId);

  Future<String> uploadLogo(
    String orgId,
    Uint8List bytes, {
    required String extension,
  });
  Future<String?> logoSignedUrl(String? path);
  Future<void> uploadLogoForOrg({
    required String orgId,
    required Uint8List bytes,
    required String extension,
  });

  Future<String> uploadCover(
    String orgId,
    Uint8List bytes, {
    required String extension,
  });
  Future<void> uploadCoverForOrg({
    required String orgId,
    required Uint8List bytes,
    required String extension,
  });

  Future<List<OrganizationImageModel>> fetchOrganizationImages(String orgId);
  Future<OrganizationImageModel> addOrganizationImage({
    required String orgId,
    required Uint8List bytes,
    required String extension,
    String? title,
  });
  Future<void> deleteOrganizationImage(OrganizationImageModel image);
}

class OrganizationWithRole {
  const OrganizationWithRole({required this.organization, required this.role});

  final OrganizationModel organization;
  final MemberRole role;

  factory OrganizationWithRole.fromJson(Map<String, dynamic> json) {
    final orgData = json['organizations'] as Map<String, dynamic>;
    return OrganizationWithRole(
      organization: OrganizationModel.fromJson(orgData),
      role: MemberRole.fromString(json['role'] as String),
    );
  }
}

class OrganizationMemberWithProfile {
  const OrganizationMemberWithProfile({
    required this.member,
    required this.profileName,
    this.profilePhone,
  });

  final OrganizationMemberModel member;
  final String profileName;
  final String? profilePhone;

  factory OrganizationMemberWithProfile.fromJson(Map<String, dynamic> json) {
    final profile = json['profiles'] as Map<String, dynamic>?;
    final firstName = profile?['first_name'] as String? ?? '';
    final lastName = profile?['last_name'] as String? ?? '';
    final fullName = '$firstName $lastName'.trim();

    return OrganizationMemberWithProfile(
      member: OrganizationMemberModel.fromJson(json),
      profileName: fullName.isNotEmpty ? fullName : 'Sin nombre',
      profilePhone: profile?['phone_number'] as String?,
    );
  }
}

/// Métricas de visitas de una academia (`get_organization_views_stats`).
class OrganizationViewsStats {
  const OrganizationViewsStats({
    required this.totalViews,
    required this.currentMonthViews,
    required this.uniqueMonthUsers,
    required this.monthlyHistory,
    required this.monthSources,
  });

  final int totalViews;
  final int currentMonthViews;
  final int uniqueMonthUsers;

  /// Cada fila: `year_month`, `views_count` y `unique_users`.
  final List<Map<String, dynamic>> monthlyHistory;

  /// Cada fila: `source` y `count`.
  final List<Map<String, dynamic>> monthSources;

  factory OrganizationViewsStats.fromJson(Map<String, dynamic> json) {
    List<Map<String, dynamic>> rows(Object? raw) => (raw as List? ?? const [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();

    return OrganizationViewsStats(
      totalViews: (json['total_views'] as num?)?.toInt() ?? 0,
      currentMonthViews: (json['current_month_views'] as num?)?.toInt() ?? 0,
      uniqueMonthUsers: (json['unique_month_users'] as num?)?.toInt() ?? 0,
      monthlyHistory: rows(json['monthly_history']),
      monthSources: rows(json['month_sources']),
    );
  }
}
