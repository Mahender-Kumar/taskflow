import '../../domain/entities/org_member.dart';
import '../../domain/entities/org_role.dart';

class OrgMemberModel {
  const OrgMemberModel({required this.orgId, required this.userId, required this.role});

  factory OrgMemberModel.fromJson(Map<String, dynamic> json) {
    return OrgMemberModel(
      orgId: json['org_id'] as String,
      userId: json['user_id'] as String,
      role: OrgRole.fromJson(json['role'] as String),
    );
  }

  final String orgId;
  final String userId;
  final OrgRole role;

  Map<String, dynamic> toJson() => {
        'org_id': orgId,
        'user_id': userId,
        'role': role.toJson(),
      };

  OrgMember toEntity() => OrgMember(orgId: orgId, userId: userId, role: role);
}
