import 'package:mocktail/mocktail.dart';
import 'package:taskflow/domain/entities/app_user.dart';
import 'package:taskflow/domain/entities/auth_session.dart';
import 'package:taskflow/domain/entities/org_role.dart';
import 'package:taskflow/domain/repositories/auth_repository.dart';
import 'package:taskflow/presentation/features/auth/cubit/auth_session_cubit.dart';

import 'mocktail_fallbacks.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

/// Builds an [AuthSessionCubit] that is already authenticated and whose
/// access token never appears expired, so feature cubits under test
/// (`ProjectListCubit`, `TaskListCubit`, ...) can call `ensureValidSession()`
/// without exercising the refresh flow — that flow has its own dedicated
/// tests in `auth_session_cubit_test.dart`.
({AuthSessionCubit cubit, MockAuthRepository authRepository, AuthSession session}) buildAuthenticatedSession({
  OrgRole role = OrgRole.orgAdmin,
  String orgId = 'org_a1b2c3',
  String userId = 'user_001',
}) {
  registerCommonFallbackValues();
  final authRepository = MockAuthRepository();
  final session = AuthSession(
    user: AppUser(id: userId, name: 'Test User', email: 'test@nimbusdigital.test'),
    orgId: orgId,
    role: role,
    accessToken: 'access',
    refreshToken: 'refresh',
    accessExpiresAt: DateTime.now().add(const Duration(minutes: 15)),
    refreshExpiresAt: DateTime.now().add(const Duration(days: 7)),
  );
  when(() => authRepository.ensureValidSession(any())).thenAnswer((_) async => session);

  final cubit = AuthSessionCubit(authRepository)..setSession(session);
  return (cubit: cubit, authRepository: authRepository, session: session);
}
