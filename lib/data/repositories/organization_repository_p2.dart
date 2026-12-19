part of 'organization_repository.dart';

class OrganizationRepository implements IOrganizationRepository {
  const OrganizationRepository({OrganizationService? service})
    : _service = service ?? const OrganizationService();

  final OrganizationService _service;

  @override
  Future<List<OrganizationWithRole>> fetchMyOrganizations() async {
    final rows = await _service.fetchMyOrganizations();
    return rows.map((row) => OrganizationWithRole.fromJson(row)).toList();
  }

  @override
  Future<OrganizationModel?> fetchOrganization(String orgId) async {
    final raw = await _service.fetchOrganization(orgId);
    return raw != null ? OrganizationModel.fromJson(raw) : null;
  }

  @override
  Future<OrganizationViewsStats> fetchOrganizationViewsStats(
    String orgId,
  ) async {
    final raw = await _service.fetchOrganizationViewsStats(orgId);
    return OrganizationViewsStats.fromJson(raw);
  }

  @override
  Future<void> recordOrganizationView(String orgId, {String source = 'app'}) =>
      _service.recordOrganizationView(orgId, source: source);

  @override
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
  }) async {
    final raw = await _service.createOrganization(
      name: name,
      legalName: legalName,
      description: description,
      email: email,
      phoneNumber: phoneNumber,
      websiteUrl: websiteUrl,
      departmentId: departmentId,
      provinceId: provinceId,
      municipalityId: municipalityId,
      locationName: locationName,
      address: address,
      latitude: latitude,
      longitude: longitude,
    );
    return OrganizationModel.fromJson(raw);
  }

  @override
  Future<void> updateOrganization(String orgId, Map<String, dynamic> data) =>
      _service.updateOrganization(orgId, data);

  @override
  Future<void> deleteOrganization(String orgId) =>
      _service.deleteOrganization(orgId);

  @override
  Future<List<String>> fetchOrganizationDanceCategoryIds(String orgId) =>
      _service.fetchOrganizationDanceCategoryIds(orgId);

  @override
  Future<void> setOrganizationDanceCategories(
    String orgId,
    List<String> danceCategoryIds,
  ) => _service.setOrganizationDanceCategories(orgId, danceCategoryIds);

  @override
  Future<List<OrganizationMemberWithProfile>> fetchMembers(String orgId) async {
    final rows = await _service.fetchMembers(orgId);
    return rows
        .map((row) => OrganizationMemberWithProfile.fromJson(row))
        .toList();
  }

  @override
  Future<void> addMember({
    required String orgId,
    required String userId,
    required String role,
  }) => _service.addMember(orgId: orgId, userId: userId, role: role);

  @override
  Future<void> updateMemberRole({
    required String memberId,
    required String newRole,
  }) => _service.updateMemberRole(memberId: memberId, newRole: newRole);

  @override
  Future<void> removeMember(String memberId) => _service.removeMember(memberId);

  @override
  Future<void> sendInvitation({
    required String orgId,
    required String email,
    required String role,
  }) => _service.sendInvitation(orgId: orgId, email: email, role: role);

  @override
  Future<List<OrganizationInvitationModel>> fetchOrgInvitations(
    String orgId,
  ) async =>
      (await _service.fetchOrgInvitations(orgId))
          .map((row) => OrganizationInvitationModel.fromJson(row))
          .toList();

  @override
  Future<List<OrganizationInvitationModel>> fetchMyInvitations() async =>
      (await _service.fetchMyInvitations())
          .map((row) => OrganizationInvitationModel.fromJson(row))
          .toList();

  @override
  Future<Map<String, dynamic>> acceptInvitation(String invitationId) =>
      _service.acceptInvitation(invitationId);

  @override
  Future<Map<String, dynamic>> declineInvitation(String invitationId) =>
      _service.declineInvitation(invitationId);

  @override
  Future<void> cancelInvitation(String invitationId) =>
      _service.cancelInvitation(invitationId);

  @override
  Future<String> uploadLogo(
    String orgId,
    Uint8List bytes, {
    required String extension,
  }) => _service.uploadLogo(orgId, bytes, extension: extension);

  @override
  Future<String?> logoSignedUrl(String? path) => _service.logoSignedUrl(path);

  @override
  Future<void> uploadLogoForOrg({
    required String orgId,
    required Uint8List bytes,
    required String extension,
  }) => _service.uploadLogoForOrg(
    orgId: orgId,
    bytes: bytes,
    extension: extension,
  );

  @override
  Future<String> uploadCover(
    String orgId,
    Uint8List bytes, {
    required String extension,
  }) => _service.uploadCover(orgId, bytes, extension: extension);

  @override
  Future<void> uploadCoverForOrg({
    required String orgId,
    required Uint8List bytes,
    required String extension,
  }) => _service.uploadCoverForOrg(
    orgId: orgId,
    bytes: bytes,
    extension: extension,
  );

  @override
  Future<List<OrganizationImageModel>> fetchOrganizationImages(
    String orgId,
  ) async {
    final rows = await _service.fetchOrganizationImages(orgId);
    return rows.map(OrganizationImageModel.fromJson).toList();
  }

  @override
  Future<OrganizationImageModel> addOrganizationImage({
    required String orgId,
    required Uint8List bytes,
    required String extension,
    String? title,
  }) async {
    final row = await _service.addOrganizationImage(
      orgId: orgId,
      bytes: bytes,
      extension: extension,
      title: title,
    );
    return OrganizationImageModel.fromJson(row);
  }

  @override
  Future<void> deleteOrganizationImage(OrganizationImageModel image) =>
      _service.deleteOrganizationImage(image);
}
