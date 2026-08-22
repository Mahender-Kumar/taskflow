import '../../core/errors/exceptions.dart';
import '../../core/network/simulated_network.dart';
import '../../domain/entities/app_user.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/org_role.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/mock_data_source.dart';
import '../datasources/secure_token_local_datasource.dart';

final _emailPattern = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

class AuthRepositoryImpl implements AuthRepository {
  AuthRepositoryImpl(this._dataSource, this._tokenStorage, this._simulatedNetwork);

  final MockDataSource _dataSource;
  final SecureTokenLocalDataSource _tokenStorage;
  final SimulatedNetwork _simulatedNetwork;

  @override
  Future<AuthSession> login({required String email, required String password}) {
    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();

      if (email.trim().isEmpty || password.isEmpty) {
        throw const ValidationException('Email and password are required.');
      }

      final credential = _dataSource.findCredential(email.trim(), password);
      if (credential == null) {
        throw const ValidationException('Invalid email or password.');
      }

      final userModel = _dataSource.findUserByEmail(email.trim());
      if (userModel == null) {
        throw const NotFoundException('Simulated 404 — no user profile found for this account.');
      }

      final session = _buildSession(user: userModel.toEntity(), orgId: credential.orgId, role: credential.role);
      await _tokenStorage.save(_toStoredSession(session));
      return session;
    });
  }

  @override
  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
  }) {
    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();

      if (name.trim().isEmpty) {
        throw const ValidationException('Name is required.');
      }
      if (!_emailPattern.hasMatch(email.trim())) {
        throw const ValidationException('Enter a valid email address.');
      }
      if (password.length < 8) {
        throw const ValidationException('Password must be at least 8 characters.');
      }
      if (_dataSource.findUserByEmail(email.trim()) != null) {
        throw const ValidationException('An account with this email already exists.');
      }

      // Per the assignment, registration only needs to simulate success in
      // local state — the new user is not persisted to the mock dataset and
      // (unlike login) this session is intentionally not written to secure
      // storage, so it does not survive an app restart. See README "Known
      // limitations".
      final org = _dataSource.getOrganizations().first;
      final user = AppUser(
        id: 'local_${DateTime.now().microsecondsSinceEpoch}',
        name: name.trim(),
        email: email.trim(),
      );
      return _buildSession(user: user, orgId: org.id, role: OrgRole.member);
    });
  }

  @override
  Future<AuthSession?> restoreSession() async {
    final stored = await _tokenStorage.read();
    if (stored == null) return null;

    await _dataSource.ensureLoaded();
    final userModel = _dataSource.findUserById(stored.userId);
    if (userModel == null) {
      await _tokenStorage.clear();
      return null;
    }

    var session = AuthSession(
      user: userModel.toEntity(),
      orgId: stored.orgId,
      role: stored.role,
      accessToken: stored.accessToken,
      refreshToken: stored.refreshToken,
      accessExpiresAt: stored.accessExpiresAt,
      refreshExpiresAt: stored.refreshExpiresAt,
    );

    if (session.isRefreshTokenExpired) {
      await _tokenStorage.clear();
      return null;
    }
    if (session.isAccessTokenExpired) {
      session = await _refresh(session);
    }
    return session;
  }

  @override
  Future<AuthSession> ensureValidSession(AuthSession session) async {
    if (!session.isAccessTokenExpired) return session;
    if (session.isRefreshTokenExpired) {
      await _tokenStorage.clear();
      throw const UnauthorizedException();
    }
    return _refresh(session);
  }

  @override
  Future<void> logout() => _tokenStorage.clear();

  AuthSession _buildSession({required AppUser user, required String orgId, required OrgRole role}) {
    final loginResponse = _dataSource.mockLoginResponse;
    final now = DateTime.now();
    return AuthSession(
      user: user,
      orgId: orgId,
      role: role,
      accessToken: loginResponse.accessToken,
      refreshToken: loginResponse.refreshToken,
      accessExpiresAt: now.add(Duration(seconds: loginResponse.accessTokenExpiresInSeconds)),
      refreshExpiresAt: now.add(Duration(seconds: loginResponse.refreshTokenExpiresInSeconds)),
    );
  }

  /// Simulates a token-refresh endpoint: issues a new access token and
  /// pushes the access-token expiry forward again, without touching the
  /// refresh token. Real APIs never log a token's value — neither does this.
  Future<AuthSession> _refresh(AuthSession session) async {
    final loginResponse = _dataSource.mockLoginResponse;
    final now = DateTime.now();
    final refreshed = session.copyWith(
      accessToken: '${loginResponse.accessToken}.refreshed_${now.microsecondsSinceEpoch}',
      accessExpiresAt: now.add(Duration(seconds: loginResponse.accessTokenExpiresInSeconds)),
    );
    await _tokenStorage.save(_toStoredSession(refreshed));
    return refreshed;
  }

  StoredSession _toStoredSession(AuthSession session) {
    return StoredSession(
      userId: session.user.id,
      orgId: session.orgId,
      role: session.role,
      accessToken: session.accessToken,
      refreshToken: session.refreshToken,
      accessExpiresAt: session.accessExpiresAt,
      refreshExpiresAt: session.refreshExpiresAt,
    );
  }
}
