import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/di/injector.dart';
import 'package:taskflow/domain/entities/task_item.dart';
import 'package:taskflow/domain/entities/task_priority.dart';
import 'package:taskflow/domain/entities/task_status.dart';
import 'package:taskflow/domain/repositories/task_repository.dart';
import 'package:taskflow/presentation/features/auth/cubit/auth_session_cubit.dart';
import 'package:taskflow/presentation/features/tasks/create_edit_task_screen.dart';

import '../helpers/fake_auth_session.dart';

class _MockTaskRepository extends Mock implements TaskRepository {}

class _FakeTaskItem extends Fake implements TaskItem {}

TaskItem _existingTask() => TaskItem(
      id: 'task_2004',
      projectId: 'proj_1001',
      title: 'Fix broken contact form',
      description: 'Form submissions are failing silently on Safari.',
      status: TaskStatus.todo,
      priority: TaskPriority.urgent,
      assigneeId: 'user_002',
      dueDate: DateTime(2026, 1, 8),
      createdAt: DateTime(2025, 12, 10),
    );

void main() {
  late _MockTaskRepository taskRepository;
  final auth = buildAuthenticatedSession();

  setUpAll(() => registerFallbackValue(_FakeTaskItem()));

  setUp(() async {
    taskRepository = _MockTaskRepository();
    await sl.reset();
    sl.registerSingleton<TaskRepository>(taskRepository);
    sl.registerSingleton<AuthSessionCubit>(auth.cubit);
  });

  tearDown(() => sl.reset());

  testWidgets('editing a task submits the updated fields to the repository', (tester) async {
    final existing = _existingTask();
    when(() => taskRepository.updateTask(any())).thenAnswer(
      (invocation) async => invocation.positionalArguments.first as TaskItem,
    );

    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(path: '/', builder: (context, state) => const Scaffold(body: Text('BACK ON DETAILS'))),
        GoRoute(
          path: '/edit',
          builder: (context, state) => CreateEditTaskScreen(projectId: existing.projectId, existing: existing),
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    router.push('/edit');
    await tester.pumpAndSettle();

    // Form should be pre-filled from `existing`.
    expect(find.text('Fix broken contact form'), findsOneWidget);
    expect(find.text('Form submissions are failing silently on Safari.'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Title'), 'Fix broken contact form (updated)');
    await tester.tap(find.widgetWithText(FilledButton, 'Save changes'));
    await tester.pumpAndSettle();

    final captured = verify(() => taskRepository.updateTask(captureAny())).captured;
    expect(captured, hasLength(1));
    final submitted = captured.single as TaskItem;
    expect(submitted.id, existing.id);
    expect(submitted.title, 'Fix broken contact form (updated)');

    // Should have popped back after a successful save.
    expect(find.text('BACK ON DETAILS'), findsOneWidget);
  });
}
