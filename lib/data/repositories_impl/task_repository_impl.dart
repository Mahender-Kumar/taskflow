import '../../core/constants/app_constants.dart';
import '../../core/errors/exceptions.dart';
import '../../core/network/simulated_network.dart';
import '../../domain/entities/cached.dart';
import '../../domain/entities/task_item.dart';
import '../../domain/entities/task_priority.dart';
import '../../domain/entities/task_status.dart';
import '../../domain/repositories/connectivity_repository.dart';
import '../../domain/repositories/task_repository.dart';
import '../datasources/cache_local_datasource.dart';
import '../datasources/mock_data_source.dart';
import '../datasources/pending_ops_local_datasource.dart';
import '../models/pending_op_model.dart';
import '../models/task_model.dart';

class TaskRepositoryImpl implements TaskRepository {
  TaskRepositoryImpl(
    this._dataSource,
    this._cache,
    this._pendingOps,
    this._connectivity,
    this._simulatedNetwork,
  );

  final MockDataSource _dataSource;
  final CacheLocalDataSource _cache;
  final PendingOpsLocalDataSource _pendingOps;
  final ConnectivityRepository _connectivity;
  final SimulatedNetwork _simulatedNetwork;

  @override
  Future<Cached<List<TaskItem>>> getTasks({required String projectId}) async {
    if (_connectivity.isOffline) {
      final cached = _cache.readTasks(projectId);
      if (cached == null) {
        throw const OfflineNoCacheException(
          "You're offline and this project's tasks haven't been loaded yet. "
          'Go online, open this project once so it can cache its tasks, then you can view/edit them offline.',
        );
      }
      final tasks =
          cached.items.map((e) => TaskModel.fromJson(e as Map<String, dynamic>).toEntity()).toList();
      return Cached(data: tasks, isStale: true, cachedAt: cached.cachedAt);
    }

    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();
      final models = _dataSource.getTasks(projectId);
      await _cache.saveTasks(projectId, models.map((m) => m.toJson()).toList());
      return Cached(data: models.map((m) => m.toEntity()).toList(), isStale: false, cachedAt: DateTime.now());
    });
  }

  @override
  Future<TaskItem> getTask(String id, {String? projectId}) async {
    if (_connectivity.isOffline && projectId != null) {
      final cached = _cache.readTasks(projectId);
      final match = cached?.items.cast<Map<String, dynamic>>().where((e) => e['id'] == id);
      if (match == null || match.isEmpty) {
        throw NotFoundException('Simulated 404 — task "$id" was not found in the offline cache.');
      }
      return TaskModel.fromJson(match.first).toEntity();
    }

    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();
      return _dataSource.getTask(id).toEntity();
    });
  }

  @override
  Future<TaskItem> createTask({
    required String projectId,
    required String title,
    required String description,
    required TaskPriority priority,
    DateTime? dueDate,
  }) {
    _assertOnline('create a task');
    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();
      final created = _dataSource
          .createTask(projectId: projectId, title: title, description: description, priority: priority, dueDate: dueDate)
          .toEntity();
      await _refreshTaskCache(projectId);
      return created;
    });
  }

  @override
  Future<TaskItem> updateTask(TaskItem task) {
    // Mirrors MockDataSource's own validation so a bad edit is rejected
    // immediately — even offline — rather than only failing much later
    // when the queued op is finally synced.
    _assertValidTaskFields(task);
    return _mutate(
      projectId: task.projectId,
      taskId: task.id,
      opType: 'update_task',
      payload: TaskModel.fromEntity(task).toJson(),
      applyLocally: (_) => task,
      applyOnline: () => _dataSource.updateTask(TaskModel.fromEntity(task)).toEntity(),
    );
  }

  @override
  Future<void> deleteTask(String id) {
    _assertOnline('delete a task');
    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();
      final projectId = _dataSource.getTask(id).projectId;
      _dataSource.deleteTask(id);
      await _refreshTaskCache(projectId);
    });
  }

  @override
  Future<TaskItem> updateStatus({
    required String projectId,
    required String taskId,
    required TaskStatus status,
  }) {
    return _mutate(
      projectId: projectId,
      taskId: taskId,
      opType: 'update_status',
      payload: {'status': status.toJson()},
      applyLocally: (task) => task.copyWith(status: status),
      applyOnline: () => _dataSource.updateStatus(taskId, status).toEntity(),
    );
  }

  @override
  Future<TaskItem> updatePriority({
    required String projectId,
    required String taskId,
    required TaskPriority priority,
  }) {
    return _mutate(
      projectId: projectId,
      taskId: taskId,
      opType: 'update_priority',
      payload: {'priority': priority.toJson()},
      applyLocally: (task) => task.copyWith(priority: priority),
      applyOnline: () => _dataSource.updatePriority(taskId, priority).toEntity(),
    );
  }

  @override
  Future<TaskItem> setAssignee({
    required String projectId,
    required String taskId,
    required String? userId,
  }) {
    return _mutate(
      projectId: projectId,
      taskId: taskId,
      opType: 'set_assignee',
      payload: {'user_id': userId},
      applyLocally: (task) => task.copyWith(assigneeId: userId),
      applyOnline: () => _dataSource.setAssignee(taskId, userId).toEntity(),
    );
  }

  @override
  int get pendingOpsCount => _pendingOps.readAll().length;

  @override
  Future<int> syncPendingOps() async {
    final ops = _pendingOps.readAll();
    var synced = 0;
    await _dataSource.ensureLoaded();
    for (final op in ops) {
      switch (op.type) {
        case 'update_status':
          _dataSource.updateStatus(op.taskId, TaskStatus.fromJson(op.payload['status'] as String));
        case 'update_priority':
          _dataSource.updatePriority(op.taskId, TaskPriority.fromJson(op.payload['priority'] as String));
        case 'set_assignee':
          _dataSource.setAssignee(op.taskId, op.payload['user_id'] as String?);
        case 'update_task':
          _dataSource.updateTask(TaskModel.fromJson(op.payload));
      }
      await _pendingOps.removeById(op.id);
      synced++;
    }
    return synced;
  }

  /// Runs [applyOnline] immediately when connected; while offline, applies
  /// [applyLocally] to the cached copy of the task (optimistic update) and
  /// queues the operation so `syncPendingOps` can replay it later.
  Future<TaskItem> _mutate({
    required String projectId,
    required String taskId,
    required String opType,
    required Map<String, dynamic> payload,
    required TaskItem Function(TaskItem current) applyLocally,
    required TaskItem Function() applyOnline,
  }) async {
    if (!_connectivity.isOffline) {
      return _simulatedNetwork.run(() async {
        await _dataSource.ensureLoaded();
        final result = applyOnline();
        // Keeps the offline cache from ever going stale relative to an
        // online edit — without this, flipping to offline right after an
        // online mutation would show the pre-mutation snapshot, since the
        // cache was otherwise only refreshed by a full `getTasks()` fetch.
        await _refreshTaskCache(projectId);
        return result;
      });
    }

    final cached = _cache.readTasks(projectId);
    if (cached == null) {
      throw const OfflineNoCacheException(
        "You're offline and this project's tasks haven't been loaded yet. "
        'Go online, open this project once so it can cache its tasks, then you can edit them offline.',
      );
    }

    final items = List<Map<String, dynamic>>.from(cached.items.cast<Map<String, dynamic>>());
    final index = items.indexWhere((e) => e['id'] == taskId);
    if (index == -1) {
      throw NotFoundException('Simulated 404 — task "$taskId" was not found in the offline cache.');
    }

    final current = TaskModel.fromJson(items[index]).toEntity();
    final updated = applyLocally(current);
    items[index] = TaskModel.fromEntity(updated).toJson();
    await _cache.saveTasks(projectId, items);

    await _pendingOps.add(PendingOpModel(
      id: '${DateTime.now().microsecondsSinceEpoch}_$taskId',
      type: opType,
      taskId: taskId,
      payload: payload,
      queuedAt: DateTime.now(),
    ));

    return updated;
  }

  Future<void> _refreshTaskCache(String projectId) async {
    final models = _dataSource.getTasks(projectId);
    await _cache.saveTasks(projectId, models.map((m) => m.toJson()).toList());
  }

  void _assertValidTaskFields(TaskItem task) {
    final title = task.title.trim();
    if (title.isEmpty) {
      throw const ValidationException('Task title is required.');
    }
    if (title == AppConstants.forceValidationErrorMarker) {
      throw ValidationException(
        'Simulated validation error: Task title may not be "${AppConstants.forceValidationErrorMarker}".',
      );
    }
  }

  void _assertOnline(String action) {
    if (_connectivity.isOffline) {
      throw OfflineNoCacheException(
        "You're offline — $action requires a connection. (Status/priority/assignee/full-detail edits queue and sync automatically.)",
      );
    }
  }
}
