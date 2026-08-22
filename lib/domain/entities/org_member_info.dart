import 'package:equatable/equatable.dart';

import 'app_user.dart';
import 'org_role.dart';

/// A user joined with their role inside one specific organization —
/// convenience projection over `users` + `org_members` for the member list
/// and assignee picker.
class OrgMemberInfo extends Equatable {
  const OrgMemberInfo({required this.user, required this.role});

  final AppUser user;
  final OrgRole role;

  @override
  List<Object?> get props => [user, role];
}
