import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/di/injector.dart';
import 'package:taskflow/core/routing/app_routes.dart';
import 'package:taskflow/domain/entities/app_notification.dart';
import 'package:taskflow/domain/entities/task_item.dart';
import 'package:taskflow/domain/entities/task_priority.dart';
import 'package:taskflow/domain/entities/task_status.dart';
import 'package:taskflow/domain/repositories/notification_repository.dart';
import 'package:taskflow/domain/repositories/task_repository.dart';
import 'package:taskflow/presentation/features/auth/cubit/auth_session_cubit.dart';
import 'package:taskflow/presentation/features/notifications/notification_inbox_screen.dart';

import '../helpers/fake_auth_session.dart';

class _MockNotificationRepository extends Mock implements NotificationRepository {}

class _MockTaskRepository extends Mock implements TaskRepository {}

AppNotification _notification({required bool read}) => AppNotification(
      id: 'notif_1',
      userId: 'user_001',
      type: 'task_assigned',
      taskId: 'task_1',
      message: 'You were assigned to "Fix broken contact form"',
      read: read,
      createdAt: DateTime(2026, 1, 1),
    );

TaskItem _task() => TaskItem(
      id: 'task_1',
      projectId: 'proj_1',
      title: 'Fix broken contact form',
      description: '',
      status: TaskStatus.todo,
      priority: TaskPriority.high,
      assigneeId: null,
      dueDate: null,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  late _MockNotificationRepository notificationRepository;
  late _MockTaskRepository taskRepository;
  final auth = buildAuthenticatedSession();

  setUp(() async {
    notificationRepository = _MockNotificationRepository();
    taskRepository = _MockTaskRepository();

    await sl.reset();
    sl.registerSingleton<NotificationRepository>(notificationRepository);
    sl.registerSingleton<TaskRepository>(taskRepository);
    sl.registerSingleton<AuthSessionCubit>(auth.cubit);
  });

  tearDown(() => sl.reset());

  testWidgets('tapping an unread notification marks it read and navigates to the task', (tester) async {
    when(() => notificationRepository.getForUser(any())).thenAnswer((_) async => [_notification(read: false)]);
    when(() => notificationRepository.markRead('notif_1')).thenAnswer((_) async {});
    when(() => taskRepository.getTask('task_1')).thenAnswer((_) async => _task());

    final router = GoRouter(routes: [
      GoRoute(path: '/', builder: (context, state) => const NotificationInboxScreen()),
      GoRoute(
        path: AppRoutes.taskDetailsPattern,
        builder: (context, state) => const Text('TASK DETAILS SCREEN'),
      ),
    ]);

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    expect(find.text('You were assigned to "Fix broken contact form"'), findsOneWidget);

    await tester.tap(find.text('You were assigned to "Fix broken contact form"'));
    // Marking read triggers a full list reload (its own simulated delay);
    // navigation must survive that without being cancelled by it.
    await tester.pumpAndSettle();

    expect(find.text('TASK DETAILS SCREEN'), findsOneWidget);
    verify(() => notificationRepository.markRead('notif_1')).called(1);
  });
}
