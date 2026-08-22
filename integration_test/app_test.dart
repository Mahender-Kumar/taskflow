import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:taskflow/app.dart';
import 'package:taskflow/core/di/injector.dart';

/// End-to-end coverage running against the real bundled mock data asset
/// (Task 11 "Integration Tests"): login, project listing, task listing,
/// create/update task, and task assignment, finishing with logout.
///
/// Run with a device or browser attached, e.g.:
///   flutter test integration_test/app_test.dart -d chrome
/// Dashboard's own "Projects" stat-card label collides with the bottom nav's
/// "Projects" destination text, so nav taps are scoped to the NavigationBar.
Future<void> tapNavDestination(WidgetTester tester, String label) {
  return tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(label)));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await resetInjector();
    await setupInjector();
  });

  testWidgets('login, browse projects/tasks, create + assign a task, then log out', (tester) async {
    await tester.pumpWidget(const TaskFlowApp());
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // --- Login -----------------------------------------------------------
    expect(find.text('Sign in to your organization'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Email'), 'ava.admin@nimbusdigital.test');
    await tester.enterText(find.widgetWithText(TextFormField, 'Password'), 'Password123!');
    await tester.tap(find.widgetWithText(FilledButton, 'Log in'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Dashboard'), findsWidgets);

    // --- Project listing ---------------------------------------------------
    await tapNavDestination(tester, 'Projects');
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Website Relaunch'), findsOneWidget);

    // --- Project details / task listing ------------------------------------
    await tester.tap(find.text('Website Relaunch'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Tasks'), findsOneWidget);
    expect(find.text('Fix broken contact form'), findsOneWidget);

    // --- Create a task -------------------------------------------------
    await tester.tap(find.widgetWithText(FloatingActionButton, 'New task'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Title'), 'Integration test task');
    await tester.tap(find.widgetWithText(FilledButton, 'Create task'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    // The new task is appended after the project's existing tasks, so it may
    // start below the fold in a lazily-built sliver list. Only one
    // Scrollable exists on screen at this point in the flow.
    await tester.scrollUntilVisible(find.text('Integration test task'), 200, scrollable: find.byType(Scrollable));

    // --- Update the task: open it, change status, assign a user ----------
    await tester.tap(find.text('Integration test task'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    await tester.tap(find.widgetWithText(ChoiceChip, 'In progress'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    await tester.tap(find.widgetWithText(TextButton, 'Change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marcus Lee'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Marcus Lee'), findsWidgets);

    // --- Back to the task list, confirm it reflects the update ------------
    // Scroll position from the earlier scrollUntilVisible call is preserved
    // across the child push/pop, so the task should still be in view here.
    await tester.pageBack();
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(find.text('Marcus Lee'), findsWidgets);

    // --- Log out -----------------------------------------------------------
    await tester.pageBack();
    await tester.pumpAndSettle(const Duration(seconds: 1));
    await tapNavDestination(tester, 'Profile');
    await tester.pumpAndSettle(const Duration(seconds: 1));

    // The button is likely below the fold in Profile's ListView (which is
    // still lazily built even when constructed with a fixed `children:`
    // list), so scroll it into view first, scoped to Profile's keyed
    // ListView to avoid the other (still-alive) shell tabs' own Scrollables.
    final logoutIconFinder = find.byIcon(Icons.logout);
    await tester.scrollUntilVisible(
      logoutIconFinder,
      200,
      scrollable: find.descendant(of: find.byKey(const Key('profileListView')), matching: find.byType(Scrollable)),
    );
    // `OutlinedButton.icon(...)` builds a private subclass at runtime, so
    // `find.widgetWithText(OutlinedButton, ...)`'s exact-type match would
    // never find it — its icon is unique on screen instead.
    await tester.tap(logoutIconFinder);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Log out'));
    await tester.pumpAndSettle(const Duration(seconds: 2));

    expect(find.text('Sign in to your organization'), findsOneWidget);
  });
}
