import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/core/routing/app_routes.dart';
import 'package:taskflow/core/routing/redirect_decider.dart';
import 'package:taskflow/domain/entities/app_user.dart';
import 'package:taskflow/domain/entities/auth_session.dart';
import 'package:taskflow/domain/entities/org_role.dart';
import 'package:taskflow/presentation/features/auth/cubit/auth_session_cubit.dart';

AuthSession _session() {
  return AuthSession(
    user: const AppUser(id: 'user_001', name: 'Ava', email: 'ava@nimbusdigital.test'),
    orgId: 'org_a1b2c3',
    role: OrgRole.orgAdmin,
    accessToken: 'access',
    refreshToken: 'refresh',
    accessExpiresAt: DateTime.now().add(const Duration(minutes: 15)),
    refreshExpiresAt: DateTime.now().add(const Duration(days: 7)),
  );
}

void main() {
  test('while Unknown, always detours to Splash without losing the original page', () {
    final decider = RedirectDecider();
    expect(
      decider.decide(authState: const AuthSessionUnknown(), location: '/projects/proj_1001'),
      AppRoutes.splash,
    );
  });

  test('while Unknown, staying on Splash itself does not redirect', () {
    final decider = RedirectDecider();
    expect(decider.decide(authState: const AuthSessionUnknown(), location: AppRoutes.splash), isNull);
  });

  test('unauthenticated resolves Splash to Login', () {
    final decider = RedirectDecider();
    expect(
      decider.decide(authState: const AuthSessionUnauthenticated(), location: AppRoutes.splash),
      AppRoutes.login,
    );
  });

  test(
    'a page visited before the session resolved (e.g. a web page refresh) is restored '
    'once authenticated, instead of always landing on Home',
    () {
      final decider = RedirectDecider();

      // The user was on a project's page; the app restarted (Unknown) with
      // the browser still showing that URL.
      decider.decide(authState: const AuthSessionUnknown(), location: '/projects/proj_1001');

      // Splash resolves the session.
      final result = decider.decide(authState: AuthSessionAuthenticated(_session()), location: AppRoutes.splash);

      expect(result, '/projects/proj_1001');
    },
  );

  test('with no remembered page, Splash resolves to Home once authenticated', () {
    final decider = RedirectDecider();
    final result = decider.decide(authState: AuthSessionAuthenticated(_session()), location: AppRoutes.splash);
    expect(result, AppRoutes.home);
  });

  test('the remembered page is only used once', () {
    final decider = RedirectDecider();
    decider.decide(authState: const AuthSessionUnknown(), location: '/projects/proj_1001');
    decider.decide(authState: AuthSessionAuthenticated(_session()), location: AppRoutes.splash);

    // A later, unrelated visit to Splash (e.g. after logging out and back
    // in) should not still redirect to the old remembered page.
    final second = decider.decide(authState: AuthSessionAuthenticated(_session()), location: AppRoutes.splash);
    expect(second, AppRoutes.home);
  });

  test('visiting Login/Register directly while Unknown is not remembered as a page to restore', () {
    final decider = RedirectDecider();
    decider.decide(authState: const AuthSessionUnknown(), location: AppRoutes.login);
    final result = decider.decide(authState: AuthSessionAuthenticated(_session()), location: AppRoutes.splash);
    expect(result, AppRoutes.home);
  });

  test('logged in but on Login/Register redirects to Home', () {
    final decider = RedirectDecider();
    expect(
      decider.decide(authState: AuthSessionAuthenticated(_session()), location: AppRoutes.login),
      AppRoutes.home,
    );
  });

  test('logged out and on a protected page redirects to Login', () {
    final decider = RedirectDecider();
    expect(
      decider.decide(authState: const AuthSessionUnauthenticated(), location: '/projects/proj_1001'),
      AppRoutes.login,
    );
  });

  test('logged in on an already-appropriate page does not redirect', () {
    final decider = RedirectDecider();
    expect(
      decider.decide(authState: AuthSessionAuthenticated(_session()), location: '/projects/proj_1001'),
      isNull,
    );
  });
}
