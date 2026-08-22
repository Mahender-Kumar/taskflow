import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../domain/entities/auth_session.dart';
import '../../../../domain/repositories/auth_repository.dart';

sealed class AuthSessionState extends Equatable {
  const AuthSessionState();

  @override
  List<Object?> get props => [];
}

/// Splash / session-check is still in progress.
class AuthSessionUnknown extends AuthSessionState {
  const AuthSessionUnknown();
}

class AuthSessionAuthenticated extends AuthSessionState {
  const AuthSessionAuthenticated(this.session);

  final AuthSession session;

  @override
  List<Object?> get props => [session];
}

class AuthSessionUnauthenticated extends AuthSessionState {
  const AuthSessionUnauthenticated();
}

/// The single source of truth for whether the app is logged in. Both
/// `go_router`'s redirect guard and every authenticated feature cubit read
/// from this so a logout (or an expired refresh token) immediately blocks
/// access to protected screens.
class AuthSessionCubit extends Cubit<AuthSessionState> {
  AuthSessionCubit(this._authRepository) : super(const AuthSessionUnknown());

  final AuthRepository _authRepository;

  Future<void> checkExistingSession() async {
    try {
      // `.timeout(...)` guards against the underlying secure-storage plugin
      // call never resolving at all (observed on some Android emulator
      // images the first time the keystore is touched) — without it, a hang
      // here has no exception for the catch below to react to, and Splash
      // would be stuck forever.
      final session = await _authRepository.restoreSession().timeout(const Duration(seconds: 5));
      emit(session == null ? const AuthSessionUnauthenticated() : AuthSessionAuthenticated(session));
    } catch (_) {
      // Whatever went wrong reading/refreshing a persisted session (secure
      // storage being unavailable, a corrupted entry, ...), the user should
      // land on Login rather than being stuck on Splash forever.
      emit(const AuthSessionUnauthenticated());
    }
  }

  void setSession(AuthSession session) => emit(AuthSessionAuthenticated(session));

  /// Called by feature cubits before they hit an authenticated repository
  /// method. Refreshes the access token first if it has expired (Task 02:
  /// "demonstrate a mock refresh flow"), simulating what an HTTP
  /// interceptor would do before attaching an Authorization header.
  Future<AuthSession> ensureValidSession() async {
    final current = state;
    if (current is! AuthSessionAuthenticated) {
      throw const UnauthorizedException('You must be logged in to do that.');
    }
    try {
      final refreshed = await _authRepository.ensureValidSession(current.session);
      if (refreshed != current.session) emit(AuthSessionAuthenticated(refreshed));
      return refreshed;
    } on UnauthorizedException {
      // The refresh token itself expired — there is no valid session left.
      emit(const AuthSessionUnauthenticated());
      rethrow;
    }
  }

  Future<void> logout() async {
    await _authRepository.logout();
    emit(const AuthSessionUnauthenticated());
  }
}
