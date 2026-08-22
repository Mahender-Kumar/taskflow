import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/di/injector.dart';
import 'package:taskflow/domain/entities/task_item.dart';
import 'package:taskflow/domain/entities/task_priority.dart';
import 'package:taskflow/domain/entities/task_status.dart';
import 'package:taskflow/domain/repositories/org_member_repository.dart';
import 'package:taskflow/domain/repositories/task_repository.dart';
import 'package:taskflow/domain/usecases/assign_task_usecase.dart';
import 'package:taskflow/presentation/features/auth/cubit/auth_session_cubit.dart';
import 'package:taskflow/presentation/features/tasks/task_details_screen.dart';

import '../helpers/fake_auth_session.dart';

class _MockTaskRepository extends Mock implements TaskRepository {}

class _MockAssignTaskUseCase extends Mock implements AssignTaskUseCase {}

class _MockOrgMemberRepository extends Mock implements OrgMemberRepository {}

TaskItem _task(TaskStatus status) => TaskItem(
      id: 'task_1',
      projectId: 'proj_1',
      title: 'Fix broken contact form',
      description: 'Form submissions are failing silently.',
      status: status,
      priority: TaskPriority.high,
      assigneeId: null,
      dueDate: null,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  late _MockTaskRepository taskRepository;
  late _MockOrgMemberRepository orgMemberRepository;
  final auth = buildAuthenticatedSession();

  setUp(() async {
    taskRepository = _MockTaskRepository();
    orgMemberRepository = _MockOrgMemberRepository();

    await sl.reset();
    sl.registerSingleton<TaskRepository>(taskRepository);
    sl.registerSingleton<AssignTaskUseCase>(_MockAssignTaskUseCase());
    sl.registerSingleton<OrgMemberRepository>(orgMemberRepository);
    sl.registerSingleton<AuthSessionCubit>(auth.cubit);

    when(() => orgMemberRepository.getOrgMembers(any())).thenAnswer((_) async => []);
  });

  tearDown(() => sl.reset());

  testWidgets('tapping a status chip calls the repository and updates the badge', (tester) async {
    when(() => taskRepository.getTask('task_1', projectId: 'proj_1'))
        .thenAnswer((_) async => _task(TaskStatus.todo));
    when(() => taskRepository.updateStatus(projectId: 'proj_1', taskId: 'task_1', status: TaskStatus.done))
        .thenAnswer((_) async => _task(TaskStatus.done));

    await tester.pumpWidget(const MaterialApp(
      home: TaskDetailsScreen(projectId: 'proj_1', taskId: 'task_1'),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Fix broken contact form'), findsOneWidget);

    await tester.tap(find.widgetWithText(ChoiceChip, 'Done'));
    await tester.pumpAndSettle();

    verify(() => taskRepository.updateStatus(projectId: 'proj_1', taskId: 'task_1', status: TaskStatus.done))
        .called(1);
  });
}
