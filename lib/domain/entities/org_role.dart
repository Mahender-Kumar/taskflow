/// A user's role within a single organization (`org_members.role` in the
/// mock data). Only two roles exist in the assignment brief.
enum OrgRole {
  orgAdmin,
  member;

  static OrgRole fromJson(String value) {
    switch (value) {
      case 'org_admin':
        return OrgRole.orgAdmin;
      case 'member':
        return OrgRole.member;
      default:
        throw ArgumentError('Unknown org role: $value');
    }
  }

  String toJson() => switch (this) {
        OrgRole.orgAdmin => 'org_admin',
        OrgRole.member => 'member',
      };

  String get label => switch (this) {
        OrgRole.orgAdmin => 'Admin',
        OrgRole.member => 'Member',
      };
}
