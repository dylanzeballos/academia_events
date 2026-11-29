class OrganizationMemberModel {
  const OrganizationMemberModel({
    required this.id,
    required this.organizationId,
    required this.userId,
    required this.role,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
    this.userName,
    this.userEmail,
  });

  final String id;
  final String organizationId;
  final String userId;
  final MemberRole role;
  final bool isActive;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  final String? userName;
  final String? userEmail;

  factory OrganizationMemberModel.fromJson(Map<String, dynamic> json) {
    return OrganizationMemberModel(
      id: json['id'] as String,
      organizationId: json['organization_id'] as String,
      userId: json['user_id'] as String,
      role: MemberRole.fromString(json['role'] as String),
      isActive: (json['is_active'] as bool?) ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'] as String)
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'] as String)
          : null,
      userName: json['user_name'] as String?,
      userEmail: json['user_email'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'organization_id': organizationId,
    'user_id': userId,
    'role': role.value,
    'is_active': isActive,
  };

  OrganizationMemberModel copyWith({MemberRole? role, bool? isActive}) {
    return OrganizationMemberModel(
      id: id,
      organizationId: organizationId,
      userId: userId,
      role: role ?? this.role,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt,
      updatedAt: updatedAt,
      userName: userName,
      userEmail: userEmail,
    );
  }
}

enum MemberRole {
  owner,
  admin,
  instructor,
  checkInStaff,
  member;

  /// Valores reales del enum `organization_member_role` en Postgres.
  static MemberRole fromString(String value) => switch (value) {
    'owner' => MemberRole.owner,
    'admin' => MemberRole.admin,
    'instructor' => MemberRole.instructor,
    'check_in_staff' => MemberRole.checkInStaff,
    'member' => MemberRole.member,
    _ => MemberRole.member,
  };

  String get value => switch (this) {
    MemberRole.owner => 'owner',
    MemberRole.admin => 'admin',
    MemberRole.instructor => 'instructor',
    MemberRole.checkInStaff => 'check_in_staff',
    MemberRole.member => 'member',
  };

  String get displayName => switch (this) {
    MemberRole.owner => 'Propietario',
    MemberRole.admin => 'Administrador',
    MemberRole.instructor => 'Instructor',
    MemberRole.checkInStaff => 'Personal de acceso',
    MemberRole.member => 'Miembro',
  };

  bool get canEditOrg => this == MemberRole.owner || this == MemberRole.admin;
  bool get canManageMembers =>
      this == MemberRole.owner || this == MemberRole.admin;

  /// Crear/editar/eliminar clases, horarios, sesiones y eventos.
  bool get canManageClasses =>
      this == MemberRole.owner ||
      this == MemberRole.admin ||
      this == MemberRole.instructor;
  bool get canManageSchedules =>
      this == MemberRole.owner ||
      this == MemberRole.admin ||
      this == MemberRole.instructor;
  bool get canCancelSession =>
      this == MemberRole.owner ||
      this == MemberRole.admin ||
      this == MemberRole.instructor;
  bool get canManageEvents =>
      this == MemberRole.owner ||
      this == MemberRole.admin ||
      this == MemberRole.instructor;
  bool get canManageAccessPoints =>
      this == MemberRole.owner || this == MemberRole.admin;

  /// Publicar/suspender eventos: sigue siendo owner/admin (implica pagos y
  /// moderación de la plataforma).
  bool get canPublishEvents =>
      this == MemberRole.owner || this == MemberRole.admin;

  /// Ver reportes y escanear QR de cualquier clase/evento de la academia.
  bool get canTakeAttendance =>
      this == MemberRole.owner ||
      this == MemberRole.admin ||
      this == MemberRole.instructor ||
      this == MemberRole.checkInStaff;

  /// Marcar asistencia manual (presente/tarde/ausente). El check-in staff
  /// registra por QR, no edita la planilla.
  bool get canRecordAttendance =>
      this == MemberRole.owner ||
      this == MemberRole.admin ||
      this == MemberRole.instructor;

  bool get canChangeRoles => this == MemberRole.owner;
  bool get isOwner => this == MemberRole.owner;
}
