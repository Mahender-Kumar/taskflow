import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/errors/exceptions.dart';
import 'package:taskflow/domain/entities/app_user.dart';
import 'package:taskflow/domain/entities/auth_session.dart';
import 'package:taskflow/domain/entities/org_role.dart';
import 'package:taskflow/domain/repositories/auth_repository.dart';
import 'package:taskflow/presentation/features/auth/cubit/auth_session_cubit.dart';

import '../../helpers/mocktail_fallbacks.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

AuthSession _session({DateTime? accessExpiresAt}) {
  return AuthSession(
    user: const AppUser(id: 'user_001', name: 'Ava Thompson', email: 'ava@nimbusdigital.test'),
    orgId: 'org_a1b2c3',
    role: OrgRole.orgAdmin,
    accessToken: 'access-1',
    refreshToken: 'refresh-1',
    accessExpiresAt: accessExpiresAt ?? DateTime.now().add(const Duration(minutes: 15)),
    refreshExpiresAt: DateTime.now().add(const Duration(days: 7)),
  );
}

void main() {
  late _MockAuthRepository authRepository;

  setUpAll(registerCommonFallbackValues);

  setUp(() {
    authRepository = _MockAuthRepository();
  });

  group('checkExistingSession', () {
    blocTest<AuthSessionCubit, AuthSessionState>(
      'emits Unauthenticated when no session was persisted',
      setUp: () => when(() => authRepository.restoreSession()).thenAnswer((_) async => null),
      build: () => AuthSessionCubit(authRepository),
      act: (cubit) => cubit.checkExistingSession(),
      expect: () => [const AuthSessionUnauthenticated()],
    );

    blocTest<AuthSessionCubit, AuthSessionState>(
      'emits Authenticated with the restored session',
      setUp: () => when(() => authRepository.restoreSession()).thenAnswer((_) async => _session()),
      build: () => AuthSessionCubit(authRepository),
      act: (cubit) => cubit.checkExistingSession(),
      expect: () => [isA<AuthSessionAuthenticated>()],
    );
  });

  group('ensureValidSession (simulated token refresh)', () {
    test('throws UnauthorizedException when there is no session at all', () async {
      final cubit = AuthSessionCubit(authRepository);
      await expectLater(cubit.ensureValidSession(), throwsA(isA<UnauthorizedException>()));
    });

    blocTest<AuthSessionCubit, AuthSessionState>(
      'does not re-emit when the access token is still valid',
      setUp: () => when(() => authRepository.ensureValidSession(any())).thenAnswer(
        (invocation) async => invocation.positionalArguments.first as AuthSession,
      ),
      build: () => AuthSessionCubit(authRepository),
      seed: () => AuthSessionAuthenticated(_session()),
      act: (cubit) => cubit.ensureValidSession(),
      expect: () => [],
    );

    blocTest<AuthSessionCubit, AuthSessionState>(
      'emits a new Authenticated state carrying the refreshed token',
      setUp: () {
        when(() => authRepository.ensureValidSession(any())).thenAnswer(
          (invocation) async {
            final expired = invocation.positionalArguments.first as AuthSession;
            return expired.copyWith(accessToken: 'access-2', accessExpiresAt: DateTime.now().add(const Duration(minutes: 15)));
          },
        );
      },
      build: () => AuthSessionCubit(authRepository),
      seed: () => AuthSessionAuthenticated(_session(accessExpiresAt: DateTime.now().subtract(const Duration(seconds: 1)))),
      act: (cubit) => cubit.ensureValidSession(),
      expect: () => [
        isA<AuthSessionAuthenticated>().having((s) => s.session.accessToken, 'accessToken', 'access-2'),
      ],
    );

    blocTest<AuthSessionCubit, AuthSessionState>(
      'logs the session out when the refresh token has also expired',
      setUp: () => when(() => authRepository.ensureValidSession(any()))
          .thenThrow(const UnauthorizedException('refresh token expired')),
      build: () => AuthSessionCubit(authRepository),
      seed: () => AuthSessionAuthenticated(_session(accessExpiresAt: DateTime.now().subtract(const Duration(seconds: 1)))),
      act: (cubit) => cubit.ensureValidSession().catchError((_) => _session()),
      expect: () => [const AuthSessionUnauthenticated()],
    );
  });

  group('logout', () {
    blocTest<AuthSessionCubit, AuthSessionState>(
      'clears the session and emits Unauthenticated',
      setUp: () => when(() => authRepository.logout()).thenAnswer((_) async {}),
      build: () => AuthSessionCubit(authRepository),
      seed: () => AuthSessionAuthenticated(_session()),
      act: (cubit) => cubit.logout(),
      expect: () => [const AuthSessionUnauthenticated()],
      verify: (_) {
        verify(() => authRepository.logout()).called(1);
      },
    );
  });
}
