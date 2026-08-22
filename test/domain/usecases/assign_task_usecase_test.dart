import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/errors/exceptions.dart';
import 'package:taskflow/domain/entities/task_item.dart';
import 'package:taskflow/domain/entities/task_priority.dart';
import 'package:taskflow/domain/entities/task_status.dart';
import 'package:taskflow/domain/repositories/org_member_repository.dart';
import 'package:taskflow/domain/repositories/task_repository.dart';
import 'package:taskflow/domain/usecases/assign_task_usecase.dart';

class _MockTaskRepository extends Mock implements TaskRepository {}

class _MockOrgMemberRepository extends Mock implements OrgMemberRepository {}

TaskItem _task() => TaskItem(
      id: 'task_1',
      projectId: 'proj_1',
      title: 'Ship it',
      description: '',
      status: TaskStatus.todo,
      priority: TaskPriority.medium,
      assigneeId: null,
      dueDate: null,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  late _MockTaskRepository taskRepository;
  late _MockOrgMemberRepository orgMemberRepository;
  late AssignTaskUseCase useCase;

  setUp(() {
    taskRepository = _MockTaskRepository();
    orgMemberRepository = _MockOrgMemberRepository();
    useCase = AssignTaskUseCase(taskRepository, orgMemberRepository);
  });

  test('assigns the task when the user belongs to the org', () async {
    when(() => orgMemberRepository.isUserInOrg(userId: 'user_2', orgId: 'org_a1b2c3'))
        .thenAnswer((_) async => true);
    when(() => taskRepository.setAssignee(projectId: 'proj_1', taskId: 'task_1', userId: 'user_2'))
        .thenAnswer((_) async => _task());

    await useCase(projectId: 'proj_1', taskId: 'task_1', userId: 'user_2', orgId: 'org_a1b2c3');

    verify(() => taskRepository.setAssignee(projectId: 'proj_1', taskId: 'task_1', userId: 'user_2')).called(1);
  });

  test('throws ValidationException and never touches the repository when the user is outside the org', () async {
    when(() => orgMemberRepository.isUserInOrg(userId: 'user_99', orgId: 'org_a1b2c3'))
        .thenAnswer((_) async => false);

    await expectLater(
      () => useCase(projectId: 'proj_1', taskId: 'task_1', userId: 'user_99', orgId: 'org_a1b2c3'),
      throwsA(isA<ValidationException>()),
    );

    verifyNever(() => taskRepository.setAssignee(
          projectId: any(named: 'projectId'),
          taskId: any(named: 'taskId'),
          userId: any(named: 'userId'),
        ));
  });

  test('unassigning (userId null) skips the org-membership check entirely', () async {
    when(() => taskRepository.setAssignee(projectId: 'proj_1', taskId: 'task_1', userId: null))
        .thenAnswer((_) async => _task());

    await useCase(projectId: 'proj_1', taskId: 'task_1', userId: null, orgId: 'org_a1b2c3');

    verifyNever(() => orgMemberRepository.isUserInOrg(userId: any(named: 'userId'), orgId: any(named: 'orgId')));
    verify(() => taskRepository.setAssignee(projectId: 'proj_1', taskId: 'task_1', userId: null)).called(1);
  });
}
