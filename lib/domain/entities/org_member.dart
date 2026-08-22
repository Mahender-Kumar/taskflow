import 'package:equatable/equatable.dart';

import 'org_role.dart';

class OrgMember extends Equatable {
  const OrgMember({
    required this.orgId,
    required this.userId,
    required this.role,
  });

  final String orgId;
  final String userId;
  final OrgRole role;

  @override
  List<Object?> get props => [orgId, userId, role];
}
