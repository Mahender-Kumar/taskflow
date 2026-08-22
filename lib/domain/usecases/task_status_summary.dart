import '../entities/task_item.dart';
import '../entities/task_status.dart';

/// Task 03 "task summary counts grouped by status" — a pure function so
/// it's trivially unit-testable.
Map<TaskStatus, int> summarizeTasksByStatus(List<TaskItem> tasks) {
  final counts = {for (final status in TaskStatus.values) status: 0};
  for (final task in tasks) {
    counts[task.status] = (counts[task.status] ?? 0) + 1;
  }
  return counts;
}
