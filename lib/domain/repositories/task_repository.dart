import '../entities/cached.dart';
import '../entities/task_item.dart';
import '../entities/task_priority.dart';
import '../entities/task_status.dart';

abstract class TaskRepository {
  /// Returns tasks for [projectId]. Serves the offline cache (stale) when
  /// the device is in simulated offline mode.
  Future<Cached<List<TaskItem>>> getTasks({required String projectId});

  /// When [projectId] is known and the device is in simulated offline mode,
  /// this is served from that project's cached task list (so it reflects
  /// any offline edit not yet synced) instead of the live mock backend.
  /// [projectId] is optional because some callers (e.g. resolving a
  /// notification's target task) don't know it ahead of time.
  Future<TaskItem> getTask(String id, {String? projectId});

  Future<TaskItem> createTask({
    required String projectId,
    required String title,
    required String description,
    required TaskPriority priority,
    DateTime? dueDate,
  });

  Future<TaskItem> updateTask(TaskItem task);

  Future<void> deleteTask(String id);

  /// Status/priority/assignee updates accept [projectId] so that, while the
  /// device is in simulated offline mode, the mutation can be applied to
  /// the correct cached task list and queued for sync (Task 08 bonus)
  /// without the repository having to search every cached project for the
  /// task id.
  Future<TaskItem> updateStatus({
    required String projectId,
    required String taskId,
    required TaskStatus status,
  });

  Future<TaskItem> updatePriority({
    required String projectId,
    required String taskId,
    required TaskPriority priority,
  });

  /// Sets (or clears, when [userId] is null) the assignee on [taskId].
  /// Callers that need to enforce "assignee must belong to the task's org"
  /// should go through `AssignTaskUseCase` rather than calling this
  /// directly — this method trusts its caller.
  Future<TaskItem> setAssignee({
    required String projectId,
    required String taskId,
    required String? userId,
  });

  /// Number of task edits queued while offline, not yet synced (Task 08
  /// bonus) — surfaced in the UI as a "pending sync" indicator.
  int get pendingOpsCount;

  /// Replays every queued offline edit against the mock data source and
  /// clears the queue. Returns the number of operations synced.
  Future<int> syncPendingOps();
}
