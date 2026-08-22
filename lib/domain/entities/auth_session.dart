import 'package:equatable/equatable.dart';

import 'app_user.dart';
import 'org_role.dart';

/// The in-memory representation of a logged-in session. Tokens themselves
/// are persisted separately in secure storage (see
/// `SecureTokenLocalDataSource`) — this object is what the rest of the app
/// reasons about.
class AuthSession extends Equatable {
  const AuthSession({
    required this.user,
    required this.orgId,
    required this.role,
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
    required this.refreshExpiresAt,
  });

  final AppUser user;
  final String orgId;
  final OrgRole role;
  final String accessToken;
  final String refreshToken;
  final DateTime accessExpiresAt;
  final DateTime refreshExpiresAt;

  bool get isAccessTokenExpired => DateTime.now().isAfter(accessExpiresAt);
  bool get isRefreshTokenExpired => DateTime.now().isAfter(refreshExpiresAt);

  AuthSession copyWith({
    String? accessToken,
    String? refreshToken,
    DateTime? accessExpiresAt,
    DateTime? refreshExpiresAt,
  }) {
    return AuthSession(
      user: user,
      orgId: orgId,
      role: role,
      accessToken: accessToken ?? this.accessToken,
      refreshToken: refreshToken ?? this.refreshToken,
      accessExpiresAt: accessExpiresAt ?? this.accessExpiresAt,
      refreshExpiresAt: refreshExpiresAt ?? this.refreshExpiresAt,
    );
  }

  @override
  List<Object?> get props =>
      [user, orgId, role, accessToken, refreshToken, accessExpiresAt, refreshExpiresAt];
}
