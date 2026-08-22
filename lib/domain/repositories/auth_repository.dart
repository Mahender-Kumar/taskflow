import '../entities/auth_session.dart';

/// Simulated JWT-style authentication. No real network call is made — see
/// `AuthRepositoryImpl` and `MockDataSource` for how `auth_mock` in the
/// bundled JSON asset is used to validate credentials and mint mock tokens.
abstract class AuthRepository {
  Future<AuthSession> login({required String email, required String password});

  /// Simulated registration: succeeds locally without persisting the new
  /// user anywhere but in-memory/local session state, per the assignment.
  Future<AuthSession> register({
    required String name,
    required String email,
    required String password,
  });

  /// Reads any persisted session from secure storage and refreshes the
  /// access token if it has expired. Returns null if there is no session,
  /// or if the refresh token itself has expired (forcing a fresh login).
  Future<AuthSession?> restoreSession();

  /// Returns [session] unchanged if its access token is still valid,
  /// otherwise performs the mock refresh flow and returns the updated
  /// session. Throws [UnauthorizedException] if the refresh token has also
  /// expired.
  Future<AuthSession> ensureValidSession(AuthSession session);

  Future<void> logout();
}
