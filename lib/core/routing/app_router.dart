import 'package:go_router/go_router.dart';

import '../../domain/entities/task_item.dart';
import '../../presentation/app_shell/app_shell.dart';
import '../../presentation/features/auth/cubit/auth_session_cubit.dart';
import '../../presentation/features/auth/login_screen.dart';
import '../../presentation/features/auth/register_screen.dart';
import '../../presentation/features/dashboard/dashboard_screen.dart';
import '../../presentation/features/notifications/notification_inbox_screen.dart';
import '../../presentation/features/profile/profile_screen.dart';
import '../../presentation/features/projects/project_details_screen.dart';
import '../../presentation/features/projects/project_list_screen.dart';
import '../../presentation/features/splash/splash_screen.dart';
import '../../presentation/features/tasks/create_edit_task_screen.dart';
import '../../presentation/features/tasks/task_details_screen.dart';
import 'app_routes.dart';
import 'go_router_refresh_stream.dart';

GoRouter buildAppRouter(AuthSessionCubit authSessionCubit) {
  return GoRouter(
    initialLocation: AppRoutes.splash,
    refreshListenable: GoRouterRefreshStream(authSessionCubit.stream),
    redirect: (context, state) {
      final authState = authSessionCubit.state;
      final location = state.matchedLocation;

      if (authState is AuthSessionUnknown) {
        return location == AppRoutes.splash ? null : AppRoutes.splash;
      }

      final loggedIn = authState is AuthSessionAuthenticated;

      // The auth state is resolved (no longer Unknown) — Splash must always
      // hand off to Home or Login here. Without this, landing on `/splash`
      // while Unauthenticated would fall through the generic check below
      // (since `/splash` was also treated as an "auth screen") and never
      // redirect anywhere, leaving Splash's spinner on screen forever.
      if (location == AppRoutes.splash) {
        return loggedIn ? AppRoutes.home : AppRoutes.login;
      }

      final onAuthOnlyScreens = location == AppRoutes.login || location == AppRoutes.register;
      if (!loggedIn && !onAuthOnlyScreens) return AppRoutes.login;
      if (loggedIn && onAuthOnlyScreens) return AppRoutes.home;
      return null;
    },
    routes: [
      GoRoute(path: AppRoutes.splash, builder: (context, state) => const SplashScreen()),
      GoRoute(path: AppRoutes.login, builder: (context, state) => const LoginScreen()),
      GoRoute(path: AppRoutes.register, builder: (context, state) => const RegisterScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) => AppShell(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.home, builder: (context, state) => const DashboardScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.projects, builder: (context, state) => const ProjectListScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.notifications, builder: (context, state) => const NotificationInboxScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: AppRoutes.profile, builder: (context, state) => const ProfileScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: AppRoutes.projectDetailsPattern,
        builder: (context, state) => ProjectDetailsScreen(projectId: state.pathParameters['projectId']!),
      ),
      // Must be registered before the `:taskId` pattern below so the
      // literal "new" segment wins the match.
      GoRoute(
        path: AppRoutes.createTaskPattern,
        builder: (context, state) => CreateEditTaskScreen(projectId: state.pathParameters['projectId']!),
      ),
      GoRoute(
        path: AppRoutes.editTaskPattern,
        builder: (context, state) => CreateEditTaskScreen(
          projectId: state.pathParameters['projectId']!,
          existing: state.extra as TaskItem?,
        ),
      ),
      GoRoute(
        path: AppRoutes.taskDetailsPattern,
        builder: (context, state) => TaskDetailsScreen(
          projectId: state.pathParameters['projectId']!,
          taskId: state.pathParameters['taskId']!,
        ),
      ),
    ],
  );
}
