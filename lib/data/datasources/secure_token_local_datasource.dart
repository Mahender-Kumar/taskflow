import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/org_role.dart';

/// Everything persisted from a successful login. Notably absent: the
/// password — it is never written to disk (Task 02 security requirement).
class StoredSession {
  const StoredSession({
    required this.userId,
    required this.orgId,
    required this.role,
    required this.accessToken,
    required this.refreshToken,
    required this.accessExpiresAt,
    required this.refreshExpiresAt,
  });

  final String userId;
  final String orgId;
  final OrgRole role;
  final String accessToken;
  final String refreshToken;
  final DateTime accessExpiresAt;
  final DateTime refreshExpiresAt;
}

/// Wraps `flutter_secure_storage` so the access/refresh token pair is kept
/// in the platform keystore/keychain rather than plain SharedPreferences
/// (Task 02: "store the mock access_token/refresh_token pair securely").
class SecureTokenLocalDataSource {
  SecureTokenLocalDataSource([FlutterSecureStorage? storage])
      : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  Future<void> save(StoredSession session) async {
    await Future.wait([
      _storage.write(key: AppConstants.secureStorageUserIdKey, value: session.userId),
      _storage.write(key: AppConstants.secureStorageOrgIdKey, value: session.orgId),
      _storage.write(key: AppConstants.secureStorageRoleKey, value: session.role.toJson()),
      _storage.write(key: AppConstants.secureStorageAccessTokenKey, value: session.accessToken),
      _storage.write(key: AppConstants.secureStorageRefreshTokenKey, value: session.refreshToken),
      _storage.write(
        key: AppConstants.secureStorageAccessExpiresAtKey,
        value: session.accessExpiresAt.toIso8601String(),
      ),
      _storage.write(
        key: AppConstants.secureStorageRefreshExpiresAtKey,
        value: session.refreshExpiresAt.toIso8601String(),
      ),
    ]);
  }

  Future<StoredSession?> read() async {
    final values = await Future.wait([
      _storage.read(key: AppConstants.secureStorageUserIdKey),
      _storage.read(key: AppConstants.secureStorageOrgIdKey),
      _storage.read(key: AppConstants.secureStorageRoleKey),
      _storage.read(key: AppConstants.secureStorageAccessTokenKey),
      _storage.read(key: AppConstants.secureStorageRefreshTokenKey),
      _storage.read(key: AppConstants.secureStorageAccessExpiresAtKey),
      _storage.read(key: AppConstants.secureStorageRefreshExpiresAtKey),
    ]);

    if (values.any((v) => v == null)) return null;

    return StoredSession(
      userId: values[0]!,
      orgId: values[1]!,
      role: OrgRole.fromJson(values[2]!),
      accessToken: values[3]!,
      refreshToken: values[4]!,
      accessExpiresAt: DateTime.parse(values[5]!),
      refreshExpiresAt: DateTime.parse(values[6]!),
    );
  }

  Future<void> clear() async {
    await Future.wait([
      _storage.delete(key: AppConstants.secureStorageUserIdKey),
      _storage.delete(key: AppConstants.secureStorageOrgIdKey),
      _storage.delete(key: AppConstants.secureStorageRoleKey),
      _storage.delete(key: AppConstants.secureStorageAccessTokenKey),
      _storage.delete(key: AppConstants.secureStorageRefreshTokenKey),
      _storage.delete(key: AppConstants.secureStorageAccessExpiresAtKey),
      _storage.delete(key: AppConstants.secureStorageRefreshExpiresAtKey),
    ]);
  }
}
