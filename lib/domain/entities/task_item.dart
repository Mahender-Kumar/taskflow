import 'package:equatable/equatable.dart';

import 'task_priority.dart';
import 'task_status.dart';

class TaskItem extends Equatable {
  const TaskItem({
    required this.id,
    required this.projectId,
    required this.title,
    required this.description,
    required this.status,
    required this.priority,
    required this.assigneeId,
    required this.dueDate,
    required this.createdAt,
  });

  final String id;
  final String projectId;
  final String title;
  final String description;
  final TaskStatus status;
  final TaskPriority priority;
  final String? assigneeId;
  final DateTime? dueDate;
  final DateTime createdAt;

  bool get isAssigned => assigneeId != null;

  TaskItem copyWith({
    String? title,
    String? description,
    TaskStatus? status,
    TaskPriority? priority,
    Object? assigneeId = _unset,
    Object? dueDate = _unset,
  }) {
    return TaskItem(
      id: id,
      projectId: projectId,
      title: title ?? this.title,
      description: description ?? this.description,
      status: status ?? this.status,
      priority: priority ?? this.priority,
      assigneeId: identical(assigneeId, _unset) ? this.assigneeId : assigneeId as String?,
      dueDate: identical(dueDate, _unset) ? this.dueDate : dueDate as DateTime?,
      createdAt: createdAt,
    );
  }

  @override
  List<Object?> get props =>
      [id, projectId, title, description, status, priority, assigneeId, dueDate, createdAt];
}

/// Sentinel used so `copyWith` can distinguish "leave unchanged" from
/// "explicitly set to null" for nullable fields like `assigneeId`.
const _unset = Object();
