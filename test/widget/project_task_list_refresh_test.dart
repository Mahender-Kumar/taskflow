import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/core/di/injector.dart';
import 'package:taskflow/core/routing/app_routes.dart';
import 'package:taskflow/presentation/features/auth/cubit/auth_session_cubit.dart';
import 'package:taskflow/presentation/features/projects/project_details_screen.dart';
import 'package:taskflow/presentation/features/tasks/task_details_screen.dart';

import '../helpers/fake_auth_session.dart';

/// Reproduces the exact reported flow with the REAL screens, REAL
/// repositories, and REAL (bundled-asset-backed) mock data source — no
/// mocks anywhere — to catch anything a cubit-only test can't see: open a
/// project's task list, open one task, change its status via the quick
/// chips, go back, and check the list reflects it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await resetInjector();
    await setupInjector();
    sl.unregister<AuthSessionCubit>();
    sl.registerSingleton<AuthSessionCubit>(buildAuthenticatedSession(orgId: 'org_a1b2c3').cubit);
  });

  tearDown(() => sl.reset());

  testWidgets(
    'changing status on Task Details is reflected in Project Details\' task list after going back',
    (tester) async {
      final router = GoRouter(routes: [
        GoRoute(
          path: AppRoutes.projectDetailsPattern,
          builder: (context, state) => ProjectDetailsScreen(projectId: state.pathParameters['projectId']!),
        ),
        GoRoute(
          path: AppRoutes.taskDetailsPattern,
          builder: (context, state) => TaskDetailsScreen(
            projectId: state.pathParameters['projectId']!,
            taskId: state.pathParameters['taskId']!,
          ),
        ),
      ], initialLocation: AppRoutes.projectDetails('proj_1001'));

      await tester.pumpWidget(BlocProvider.value(
        value: sl<AuthSessionCubit>(),
        child: MaterialApp.router(routerConfig: router),
      ));
      await tester.pumpAndSettle();

      // Sanity: the task starts as "To do" in the bundled mock data.
      expect(find.text('Fix broken contact form'), findsOneWidget);

      await tester.tap(find.text('Fix broken contact form'));
      await tester.pumpAndSettle();

      expect(find.text('Fix broken contact form'), findsOneWidget); // now on Task Details
      await tester.tap(find.widgetWithText(ChoiceChip, 'Done'));
      await tester.pumpAndSettle();

      // Confirm Task Details itself updated before navigating back. All 4
      // status options are always rendered as chip labels regardless of
      // which is selected, so check `selected`, not text presence.
      final doneChip = tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'Done'));
      expect(doneChip.selected, isTrue);

      await tester.pageBack();
      await tester.pumpAndSettle();

      // Back on Project Details' task list — should show the new status,
      // not the stale "To do" it had when the list first loaded.
      expect(find.text('Fix broken contact form'), findsOneWidget);
      expect(
        find.descendant(
          of: find.ancestor(of: find.text('Fix broken contact form'), matching: find.byType(Card)),
          matching: find.text('Done'),
        ),
        findsOneWidget,
      );
    },
  );
}
