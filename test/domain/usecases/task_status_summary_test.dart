import 'package:flutter_test/flutter_test.dart';
import 'package:taskflow/domain/entities/task_item.dart';
import 'package:taskflow/domain/entities/task_priority.dart';
import 'package:taskflow/domain/entities/task_status.dart';
import 'package:taskflow/domain/usecases/task_status_summary.dart';

TaskItem _task(String id, TaskStatus status) => TaskItem(
      id: id,
      projectId: 'proj_1',
      title: id,
      description: '',
      status: status,
      priority: TaskPriority.medium,
      assigneeId: null,
      dueDate: null,
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  test('summarizeTasksByStatus counts every status, including zero counts', () {
    final tasks = [
      _task('1', TaskStatus.todo),
      _task('2', TaskStatus.todo),
      _task('3', TaskStatus.done),
    ];

    final summary = summarizeTasksByStatus(tasks);

    expect(summary[TaskStatus.todo], 2);
    expect(summary[TaskStatus.done], 1);
    expect(summary[TaskStatus.inProgress], 0);
    expect(summary[TaskStatus.review], 0);
  });

  test('summarizeTasksByStatus returns all-zero counts for an empty list', () {
    final summary = summarizeTasksByStatus(const []);
    expect(summary.values.every((count) => count == 0), isTrue);
    expect(summary.keys.length, TaskStatus.values.length);
  });
}
