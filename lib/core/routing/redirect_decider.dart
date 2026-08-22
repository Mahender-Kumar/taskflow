import '../../presentation/features/auth/cubit/auth_session_cubit.dart';
import 'app_routes.dart';

/// Pure decision logic for `GoRouter`'s `redirect` callback, pulled out of
/// the router itself so it can be unit tested without a `BuildContext` or
/// `GoRouterState`.
///
/// On web, reloading the page (or opening a direct link) restarts the app
/// with `AuthSessionCubit` back at `Unknown` while the browser's address
/// bar still shows whatever page the user was on. Without remembering that
/// location, resolving the session would always hand off to Home,
/// discarding the URL the user actually had loaded. This remembers the
/// first non-auth location seen while the session is still `Unknown` and
/// restores it once the session resolves to Authenticated.
class RedirectDecider {
  String? _pendingLocation;

  /// Returns the location to redirect to, or `null` to stay put.
  String? decide({required AuthSessionState authState, required String location}) {
    if (authState is AuthSessionUnknown) {
      if (location != AppRoutes.splash && location != AppRoutes.login && location != AppRoutes.register) {
        _pendingLocation = location;
      }
      return location == AppRoutes.splash ? null : AppRoutes.splash;
    }

    final loggedIn = authState is AuthSessionAuthenticated;

    // The auth state is resolved (no longer Unknown) — Splash must always
    // hand off to Home, Login, or the remembered pre-refresh location here.
    // Without this, landing on `/splash` while Unauthenticated would fall
    // through the generic check below (since `/splash` was also treated as
    // an "auth screen") and never redirect anywhere, leaving Splash's
    // spinner on screen forever.
    if (location == AppRoutes.splash) {
      if (!loggedIn) return AppRoutes.login;
      final target = _pendingLocation;
      _pendingLocation = null;
      return target ?? AppRoutes.home;
    }

    final onAuthOnlyScreens = location == AppRoutes.login || location == AppRoutes.register;
    if (!loggedIn && !onAuthOnlyScreens) return AppRoutes.login;
    if (loggedIn && onAuthOnlyScreens) return AppRoutes.home;
    return null;
  }
}
