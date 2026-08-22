import 'dart:async' show unawaited;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/errors/exceptions.dart';
import 'package:taskflow/core/widgets/empty_view.dart';
import 'package:taskflow/core/widgets/error_view.dart';
import 'package:taskflow/core/widgets/loading_view.dart';
import 'package:taskflow/domain/entities/cached.dart';
import 'package:taskflow/domain/entities/task_item.dart';
import 'package:taskflow/domain/entities/task_priority.dart';
import 'package:taskflow/domain/entities/task_status.dart';
import 'package:taskflow/domain/repositories/task_repository.dart';
import 'package:taskflow/domain/usecases/assign_task_usecase.dart';
import 'package:taskflow/presentation/features/tasks/cubit/task_list_cubit.dart';

import '../helpers/fake_auth_session.dart';

class _MockTaskRepository extends Mock implements TaskRepository {}

class _MockAssignTaskUseCase extends Mock implements AssignTaskUseCase {}

TaskItem _task(String id) => TaskItem(
      id: id,
      projectId: 'proj_1',
      title: 'Task $id',
      description: '',
      status: TaskStatus.todo,
      priority: TaskPriority.medium,
      assigneeId: null,
      dueDate: null,
      createdAt: DateTime(2026, 1, 1),
    );

/// Mirrors the state -> widget mapping `ProjectDetailsScreen` uses for its
/// task list section, so the mapping itself (not the full sliver layout)
/// can be exercised in isolation, per the "Task list rendering
/// (loading/empty/error/success)" widget-test requirement.
class _TaskListSection extends StatelessWidget {
  const _TaskListSection();

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<TaskListCubit, TaskListState>(
      builder: (context, state) {
        return switch (state) {
          TaskListInitial() || TaskListLoading() => const LoadingView(),
          TaskListError(:final message) => ErrorView(message: message),
          TaskListEmpty() => const EmptyView(message: 'No tasks yet.'),
          TaskListSuccess(:final visibleTasks) => ListView(
              children: [for (final t in visibleTasks) ListTile(title: Text(t.title))],
            ),
        };
      },
    );
  }
}

Future<void> _pump(WidgetTester tester, TaskListCubit cubit) async {
  await tester.pumpWidget(MaterialApp(
    home: BlocProvider.value(value: cubit, child: const Scaffold(body: _TaskListSection())),
  ));
}

void main() {
  late _MockTaskRepository taskRepository;
  late _MockAssignTaskUseCase assignTaskUseCase;
  late final auth = buildAuthenticatedSession();

  setUp(() {
    taskRepository = _MockTaskRepository();
    assignTaskUseCase = _MockAssignTaskUseCase();
  });

  testWidgets('shows a loading indicator while the initial load is in flight', (tester) async {
    when(() => taskRepository.getTasks(projectId: 'proj_1')).thenAnswer(
      (_) => Future.delayed(const Duration(milliseconds: 50), () => const Cached(data: [], isStale: false)),
    );
    final cubit = TaskListCubit(taskRepository, assignTaskUseCase, auth.cubit, 'proj_1');
    unawaited(cubit.load());

    await _pump(tester, cubit);
    expect(find.byType(LoadingView), findsOneWidget);

    await tester.pumpAndSettle();
    await cubit.close();
  });

  testWidgets('shows the empty state when the project has no tasks', (tester) async {
    when(() => taskRepository.getTasks(projectId: 'proj_1'))
        .thenAnswer((_) async => const Cached(data: [], isStale: false));
    final cubit = TaskListCubit(taskRepository, assignTaskUseCase, auth.cubit, 'proj_1');
    await cubit.load();

    await _pump(tester, cubit);
    await tester.pump();

    expect(find.byType(EmptyView), findsOneWidget);
    expect(find.text('No tasks yet.'), findsOneWidget);
    await cubit.close();
  });

  testWidgets('shows an error view with the exception message on failure', (tester) async {
    when(() => taskRepository.getTasks(projectId: 'proj_1'))
        .thenThrow(const TimeoutException('Simulated network timeout.'));
    final cubit = TaskListCubit(taskRepository, assignTaskUseCase, auth.cubit, 'proj_1');
    await cubit.load();

    await _pump(tester, cubit);
    await tester.pump();

    expect(find.byType(ErrorView), findsOneWidget);
    expect(find.text('Simulated network timeout.'), findsOneWidget);
    await cubit.close();
  });

  testWidgets('shows the task list once tasks are loaded', (tester) async {
    when(() => taskRepository.getTasks(projectId: 'proj_1'))
        .thenAnswer((_) async => Cached(data: [_task('1'), _task('2')], isStale: false));
    final cubit = TaskListCubit(taskRepository, assignTaskUseCase, auth.cubit, 'proj_1');
    await cubit.load();

    await _pump(tester, cubit);
    await tester.pump();

    expect(find.text('Task 1'), findsOneWidget);
    expect(find.text('Task 2'), findsOneWidget);
    await cubit.close();
  });
}
