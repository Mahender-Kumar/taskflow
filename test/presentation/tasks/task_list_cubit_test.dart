import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/errors/exceptions.dart';
import 'package:taskflow/domain/entities/cached.dart';
import 'package:taskflow/domain/entities/task_item.dart';
import 'package:taskflow/domain/entities/task_priority.dart';
import 'package:taskflow/domain/entities/task_status.dart';
import 'package:taskflow/domain/repositories/task_repository.dart';
import 'package:taskflow/domain/usecases/assign_task_usecase.dart';
import 'package:taskflow/domain/usecases/task_filters.dart';
import 'package:taskflow/presentation/features/tasks/cubit/task_list_cubit.dart';

import '../../helpers/fake_auth_session.dart';

class _MockTaskRepository extends Mock implements TaskRepository {}

class _MockAssignTaskUseCase extends Mock implements AssignTaskUseCase {}

TaskItem _task(String id, {TaskStatus status = TaskStatus.todo}) => TaskItem(
      id: id,
      projectId: 'proj_1',
      title: 'Task $id',
      description: '',
      status: status,
      priority: TaskPriority.medium,
      assigneeId: null,
      dueDate: null,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  late _MockTaskRepository taskRepository;
  late _MockAssignTaskUseCase assignTaskUseCase;
  late final auth = buildAuthenticatedSession();

  setUp(() {
    taskRepository = _MockTaskRepository();
    assignTaskUseCase = _MockAssignTaskUseCase();
    when(() => taskRepository.pendingOpsCount).thenReturn(0);
  });

  blocTest<TaskListCubit, TaskListState>(
    'load() emits [Loading, Success] with all tasks visible when no filters are set',
    setUp: () => when(() => taskRepository.getTasks(projectId: 'proj_1'))
        .thenAnswer((_) async => Cached(data: [_task('1'), _task('2')], isStale: false)),
    build: () => TaskListCubit(taskRepository, assignTaskUseCase, auth.cubit, 'proj_1'),
    act: (cubit) => cubit.load(),
    expect: () => [
      const TaskListLoading(),
      isA<TaskListSuccess>()
          .having((s) => s.allTasks.length, 'allTasks.length', 2)
          .having((s) => s.visibleTasks.length, 'visibleTasks.length', 2),
    ],
  );

  blocTest<TaskListCubit, TaskListState>(
    'load() emits [Loading, Empty] when the project has no tasks',
    setUp: () => when(() => taskRepository.getTasks(projectId: 'proj_1'))
        .thenAnswer((_) async => const Cached(data: [], isStale: false)),
    build: () => TaskListCubit(taskRepository, assignTaskUseCase, auth.cubit, 'proj_1'),
    act: (cubit) => cubit.load(),
    expect: () => [const TaskListLoading(), isA<TaskListEmpty>()],
  );

  blocTest<TaskListCubit, TaskListState>(
    'load() emits [Loading, Error] when the repository throws',
    setUp: () => when(() => taskRepository.getTasks(projectId: 'proj_1'))
        .thenThrow(const NotFoundException('Simulated 404 — project not found.')),
    build: () => TaskListCubit(taskRepository, assignTaskUseCase, auth.cubit, 'proj_1'),
    act: (cubit) => cubit.load(),
    expect: () => [const TaskListLoading(), isA<TaskListError>()],
  );

  blocTest<TaskListCubit, TaskListState>(
    'applyFilters narrows visibleTasks without re-fetching from the repository',
    setUp: () => when(() => taskRepository.getTasks(projectId: 'proj_1')).thenAnswer(
      (_) async => Cached(
        data: [_task('1', status: TaskStatus.todo), _task('2', status: TaskStatus.done)],
        isStale: false,
      ),
    ),
    build: () => TaskListCubit(taskRepository, assignTaskUseCase, auth.cubit, 'proj_1'),
    act: (cubit) async {
      await cubit.load();
      cubit.applyFilters(const TaskFilters(status: TaskStatus.done));
    },
    expect: () => [
      const TaskListLoading(),
      isA<TaskListSuccess>().having((s) => s.visibleTasks.length, 'visibleTasks.length', 2),
      isA<TaskListSuccess>()
          .having((s) => s.visibleTasks.length, 'visibleTasks.length', 1)
          .having((s) => s.visibleTasks.single.id, 'visibleTasks.single.id', '2'),
    ],
    verify: (_) => verify(() => taskRepository.getTasks(projectId: 'proj_1')).called(1),
  );

  test('updateStatus delegates to the repository and reloads', () async {
    when(() => taskRepository.getTasks(projectId: 'proj_1'))
        .thenAnswer((_) async => Cached(data: [_task('1', status: TaskStatus.done)], isStale: false));
    when(() => taskRepository.updateStatus(projectId: 'proj_1', taskId: '1', status: TaskStatus.done))
        .thenAnswer((_) async => _task('1', status: TaskStatus.done));

    final cubit = TaskListCubit(taskRepository, assignTaskUseCase, auth.cubit, 'proj_1');
    await cubit.updateStatus('1', TaskStatus.done);

    verify(() => taskRepository.updateStatus(projectId: 'proj_1', taskId: '1', status: TaskStatus.done)).called(1);
    await cubit.close();
  });
}
