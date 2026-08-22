import '../entities/org_member_info.dart';

abstract class OrgMemberRepository {
  /// Members of [orgId], joined with their user profile.
  Future<List<OrgMemberInfo>> getOrgMembers(String orgId);

  Future<bool> isUserInOrg({required String userId, required String orgId});
}
