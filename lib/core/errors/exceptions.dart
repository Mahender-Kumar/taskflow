/// Base type for every error the mock data layer can raise. Modeled after
/// what a real REST client would surface, so the repository layer (and
/// everything above it) doesn't need to change if this is ever backed by a
/// real HTTP client instead of [MockDataSource].
sealed class AppException implements Exception {
  const AppException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Simulated HTTP 404 — the requested resource does not exist in the mock
/// dataset.
class NotFoundException extends AppException {
  const NotFoundException([super.message = 'Simulated 404 — resource not found.']);
}

/// Simulated HTTP 408 / client timeout.
class TimeoutException extends AppException {
  const TimeoutException([super.message = 'Simulated network timeout. Please try again.']);
}

/// Simulated HTTP 422 — the request body failed validation.
class ValidationException extends AppException {
  const ValidationException(super.message);
}

/// Simulated HTTP 401 — no valid session / token.
class UnauthorizedException extends AppException {
  const UnauthorizedException([super.message = 'Your session has expired. Please log in again.']);
}

/// Simulated HTTP 403 — the caller is authenticated but not allowed to
/// perform this action (role/authorization check failed).
class ForbiddenException extends AppException {
  const ForbiddenException([super.message = 'You do not have permission to perform this action.']);
}

/// Raised by repositories when the device is in simulated offline mode and
/// no cached copy of the requested data exists yet.
class OfflineNoCacheException extends AppException {
  const OfflineNoCacheException(
      [super.message = "You're offline and no cached data is available yet."]);
}
