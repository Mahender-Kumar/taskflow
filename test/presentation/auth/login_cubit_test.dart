import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/errors/exceptions.dart';
import 'package:taskflow/domain/entities/app_user.dart';
import 'package:taskflow/domain/entities/auth_session.dart';
import 'package:taskflow/domain/entities/org_role.dart';
import 'package:taskflow/domain/repositories/auth_repository.dart';
import 'package:taskflow/presentation/features/auth/cubit/auth_session_cubit.dart';
import 'package:taskflow/presentation/features/auth/cubit/login_cubit.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

final _session = AuthSession(
  user: const AppUser(id: 'user_001', name: 'Ava Thompson', email: 'ava.admin@nimbusdigital.test'),
  orgId: 'org_a1b2c3',
  role: OrgRole.orgAdmin,
  accessToken: 'access',
  refreshToken: 'refresh',
  accessExpiresAt: DateTime.now().add(const Duration(minutes: 15)),
  refreshExpiresAt: DateTime.now().add(const Duration(days: 7)),
);

void main() {
  late _MockAuthRepository authRepository;
  late AuthSessionCubit authSessionCubit;

  setUp(() {
    authRepository = _MockAuthRepository();
    authSessionCubit = AuthSessionCubit(authRepository);
  });

  tearDown(() => authSessionCubit.close());

  blocTest<LoginCubit, LoginState>(
    'emits [Loading, Success] and updates AuthSessionCubit on valid credentials',
    setUp: () => when(() => authRepository.login(email: 'ava.admin@nimbusdigital.test', password: 'Password123!'))
        .thenAnswer((_) async => _session),
    build: () => LoginCubit(authRepository, authSessionCubit),
    act: (cubit) => cubit.submit(email: 'ava.admin@nimbusdigital.test', password: 'Password123!'),
    expect: () => [const LoginLoading(), LoginSuccess(_session)],
    verify: (_) => expect(authSessionCubit.state, AuthSessionAuthenticated(_session)),
  );

  blocTest<LoginCubit, LoginState>(
    'emits [Loading, Failure] with the exception message on invalid credentials',
    setUp: () => when(() => authRepository.login(email: any(named: 'email'), password: any(named: 'password')))
        .thenThrow(const ValidationException('Invalid email or password.')),
    build: () => LoginCubit(authRepository, authSessionCubit),
    act: (cubit) => cubit.submit(email: 'nobody@nimbusdigital.test', password: 'wrong'),
    expect: () => [const LoginLoading(), const LoginFailure('Invalid email or password.')],
  );
}
