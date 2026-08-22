import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/domain/entities/date_range.dart';
import 'package:taskflow/domain/entities/task_item.dart';
import 'package:taskflow/domain/entities/task_priority.dart';
import 'package:taskflow/domain/entities/task_status.dart';
import 'package:taskflow/domain/usecases/task_filters.dart';

TaskItem _task({
  required String id,
  TaskStatus status = TaskStatus.todo,
  TaskPriority priority = TaskPriority.medium,
  String? assigneeId,
  DateTime? dueDate,
}) {
  return TaskItem(
    id: id,
    projectId: 'proj_1',
    title: 'Task $id',
    description: '',
    status: status,
    priority: priority,
    assigneeId: assigneeId,
    dueDate: dueDate,
    createdAt: DateTime(2026, 1, 1),
  );
}

void main() {
  final tasks = [
    _task(id: '1', status: TaskStatus.todo, priority: TaskPriority.high, assigneeId: 'user_1', dueDate: DateTime(2026, 1, 10)),
    _task(id: '2', status: TaskStatus.inProgress, priority: TaskPriority.low, assigneeId: 'user_2', dueDate: DateTime(2026, 2, 1)),
    _task(id: '3', status: TaskStatus.done, priority: TaskPriority.high, assigneeId: null, dueDate: DateTime(2026, 1, 20)),
    _task(id: '4', status: TaskStatus.todo, priority: TaskPriority.urgent, assigneeId: 'user_1', dueDate: null),
  ];

  group('filterTasks', () {
    test('returns every task when filters are empty', () {
      expect(filterTasks(tasks, const TaskFilters()).length, tasks.length);
    });

    test('filters by status', () {
      final result = filterTasks(tasks, const TaskFilters(status: TaskStatus.todo));
      expect(result.map((t) => t.id), containsAll(['1', '4']));
      expect(result.length, 2);
    });

    test('filters by priority', () {
      final result = filterTasks(tasks, const TaskFilters(priority: TaskPriority.high));
      expect(result.map((t) => t.id), containsAll(['1', '3']));
      expect(result.length, 2);
    });

    test('filters by a specific assignee', () {
      final result = filterTasks(tasks, const TaskFilters(assigneeId: 'user_1'));
      expect(result.map((t) => t.id), containsAll(['1', '4']));
      expect(result.length, 2);
    });

    test('an empty-string assigneeId means "unassigned only"', () {
      final result = filterTasks(tasks, const TaskFilters(assigneeId: ''));
      expect(result.map((t) => t.id).toList(), ['3']);
    });

    test('filters by due-date range, excluding tasks with no due date', () {
      final result = filterTasks(
        tasks,
        TaskFilters(dueDateRange: DateRange(start: DateTime(2026, 1, 1), end: DateTime(2026, 1, 31))),
      );
      expect(result.map((t) => t.id), containsAll(['1', '3']));
      expect(result.length, 2);
    });

    test('combines multiple filters with AND semantics', () {
      final result = filterTasks(
        tasks,
        const TaskFilters(status: TaskStatus.todo, priority: TaskPriority.urgent),
      );
      expect(result.map((t) => t.id).toList(), ['4']);
    });

    test('returns an empty list when nothing matches', () {
      final result = filterTasks(tasks, const TaskFilters(status: TaskStatus.review));
      expect(result, isEmpty);
    });
  });
}
