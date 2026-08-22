import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/domain/entities/app_user.dart';
import 'package:taskflow/domain/entities/auth_session.dart';
import 'package:taskflow/domain/entities/org_role.dart';

AuthSession _session({required DateTime accessExpiresAt, required DateTime refreshExpiresAt}) {
  return AuthSession(
    user: const AppUser(id: 'user_001', name: 'Ava Thompson', email: 'ava@nimbusdigital.test'),
    orgId: 'org_a1b2c3',
    role: OrgRole.orgAdmin,
    accessToken: 'access',
    refreshToken: 'refresh',
    accessExpiresAt: accessExpiresAt,
    refreshExpiresAt: refreshExpiresAt,
  );
}

void main() {
  group('AuthSession expiry', () {
    test('isAccessTokenExpired is false before the expiry timestamp', () {
      final session = _session(
        accessExpiresAt: DateTime.now().add(const Duration(minutes: 15)),
        refreshExpiresAt: DateTime.now().add(const Duration(days: 7)),
      );
      expect(session.isAccessTokenExpired, isFalse);
    });

    test('isAccessTokenExpired is true once the access token expiry has passed', () {
      final session = _session(
        accessExpiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
        refreshExpiresAt: DateTime.now().add(const Duration(days: 7)),
      );
      expect(session.isAccessTokenExpired, isTrue);
    });

    test('isRefreshTokenExpired is true once the refresh token expiry has passed', () {
      final session = _session(
        accessExpiresAt: DateTime.now().subtract(const Duration(minutes: 20)),
        refreshExpiresAt: DateTime.now().subtract(const Duration(seconds: 1)),
      );
      expect(session.isRefreshTokenExpired, isTrue);
    });

    test('copyWith replaces only the token fields it is given', () {
      final original = _session(
        accessExpiresAt: DateTime(2026, 1, 1),
        refreshExpiresAt: DateTime(2026, 1, 8),
      );
      final refreshed = original.copyWith(accessToken: 'new-access', accessExpiresAt: DateTime(2026, 1, 1, 0, 15));

      expect(refreshed.accessToken, 'new-access');
      expect(refreshed.refreshToken, original.refreshToken);
      expect(refreshed.user, original.user);
      expect(refreshed.role, original.role);
    });
  });
}
