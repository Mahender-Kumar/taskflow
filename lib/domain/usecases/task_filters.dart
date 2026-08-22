import 'package:equatable/equatable.dart';

import '../entities/date_range.dart';
import '../entities/task_item.dart';
import '../entities/task_priority.dart';
import '../entities/task_status.dart';

/// Immutable description of the active Task List filters (Task 04). Kept as
/// plain Dart + a pure function so it's unit-testable without any Bloc or
/// Flutter dependency.
class TaskFilters extends Equatable {
  const TaskFilters({
    this.status,
    this.priority,
    this.assigneeId,
    this.dueDateRange,
  });

  final TaskStatus? status;
  final TaskPriority? priority;

  /// `''` (empty string) is used as a sentinel meaning "unassigned only";
  /// `null` means "any assignee".
  final String? assigneeId;
  final DateRange? dueDateRange;

  bool get isEmpty => status == null && priority == null && assigneeId == null && dueDateRange == null;

  TaskFilters copyWith({
    Object? status = _unset,
    Object? priority = _unset,
    Object? assigneeId = _unset,
    Object? dueDateRange = _unset,
  }) {
    return TaskFilters(
      status: identical(status, _unset) ? this.status : status as TaskStatus?,
      priority: identical(priority, _unset) ? this.priority : priority as TaskPriority?,
      assigneeId: identical(assigneeId, _unset) ? this.assigneeId : assigneeId as String?,
      dueDateRange: identical(dueDateRange, _unset) ? this.dueDateRange : dueDateRange as DateRange?,
    );
  }

  @override
  List<Object?> get props => [status, priority, assigneeId, dueDateRange];
}

const _unset = Object();

/// Pure filtering logic — no I/O, no Bloc. Unit tested directly in
/// `test/domain/usecases/task_filters_test.dart`.
List<TaskItem> filterTasks(List<TaskItem> tasks, TaskFilters filters) {
  return tasks.where((task) {
    if (filters.status != null && task.status != filters.status) return false;
    if (filters.priority != null && task.priority != filters.priority) return false;
    if (filters.assigneeId != null) {
      if (filters.assigneeId!.isEmpty) {
        if (task.isAssigned) return false;
      } else if (task.assigneeId != filters.assigneeId) {
        return false;
      }
    }
    if (filters.dueDateRange != null) {
      if (task.dueDate == null || !filters.dueDateRange!.contains(task.dueDate!)) return false;
    }
    return true;
  }).toList(growable: false);
}
