import '../../domain/entities/org_role.dart';

/// One entry of `auth_mock.test_credentials`.
class MockTestCredential {
  const MockTestCredential({
    required this.email,
    required this.password,
    required this.orgId,
    required this.role,
  });

  factory MockTestCredential.fromJson(Map<String, dynamic> json) {
    return MockTestCredential(
      email: json['email'] as String,
      password: json['password'] as String,
      orgId: json['org_id'] as String,
      role: OrgRole.fromJson(json['role'] as String),
    );
  }

  final String email;
  final String password;
  final String orgId;
  final OrgRole role;
}

/// `auth_mock.mock_login_response` — the token shape a real login/refresh
/// endpoint would return.
class MockLoginResponse {
  const MockLoginResponse({
    required this.accessToken,
    required this.refreshToken,
    required this.accessTokenExpiresInSeconds,
    required this.refreshTokenExpiresInSeconds,
  });

  factory MockLoginResponse.fromJson(Map<String, dynamic> json) {
    return MockLoginResponse(
      accessToken: json['access_token'] as String,
      refreshToken: json['refresh_token'] as String,
      accessTokenExpiresInSeconds: json['access_token_expires_in_seconds'] as int,
      refreshTokenExpiresInSeconds: json['refresh_token_expires_in_seconds'] as int,
    );
  }

  final String accessToken;
  final String refreshToken;
  final int accessTokenExpiresInSeconds;
  final int refreshTokenExpiresInSeconds;
}
