import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../domain/entities/task_item.dart';
import '../../../../domain/entities/task_priority.dart';
import '../../../../domain/entities/task_status.dart';
import '../../../../domain/repositories/task_repository.dart';
import '../../../../domain/usecases/assign_task_usecase.dart';
import '../../../../domain/usecases/task_filters.dart';
import '../../auth/cubit/auth_session_cubit.dart';

sealed class TaskListState extends Equatable {
  const TaskListState();

  @override
  List<Object?> get props => [];
}

class TaskListInitial extends TaskListState {
  const TaskListInitial();
}

class TaskListLoading extends TaskListState {
  const TaskListLoading();
}

class TaskListSuccess extends TaskListState {
  const TaskListSuccess({
    required this.allTasks,
    required this.visibleTasks,
    required this.filters,
    required this.isStale,
    this.cachedAt,
  });

  /// Every task in the project — used to compute the status summary
  /// (Task 03) independent of the active filters.
  final List<TaskItem> allTasks;

  /// `allTasks` with [filters] applied (Task 04).
  final List<TaskItem> visibleTasks;
  final TaskFilters filters;
  final bool isStale;
  final DateTime? cachedAt;

  @override
  List<Object?> get props => [allTasks, visibleTasks, filters, isStale, cachedAt];
}

/// The project genuinely has zero tasks. Distinct from "filters matched
/// nothing", which stays a [TaskListSuccess] with an empty `visibleTasks`.
class TaskListEmpty extends TaskListState {
  const TaskListEmpty({required this.isStale, this.cachedAt});

  final bool isStale;
  final DateTime? cachedAt;

  @override
  List<Object?> get props => [isStale, cachedAt];
}

class TaskListError extends TaskListState {
  const TaskListError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class TaskListCubit extends Cubit<TaskListState> {
  TaskListCubit(
    this._taskRepository,
    this._assignTaskUseCase,
    this._authSessionCubit,
    this.projectId,
  ) : super(const TaskListInitial());

  final TaskRepository _taskRepository;
  final AssignTaskUseCase _assignTaskUseCase;
  final AuthSessionCubit _authSessionCubit;
  final String projectId;

  TaskFilters _filters = const TaskFilters();

  Future<void> load() async {
    emit(const TaskListLoading());
    await _fetch();
  }

  Future<void> refresh() => _fetch();

  Future<void> _fetch() async {
    try {
      await _authSessionCubit.ensureValidSession();
      final result = await _taskRepository.getTasks(projectId: projectId);
      _emitFromAllTasks(result.data, isStale: result.isStale, cachedAt: result.cachedAt);
    } on AppException catch (e) {
      emit(TaskListError(e.message));
    } catch (_) {
      emit(const TaskListError('Something went wrong. Please try again.'));
    }
  }

  void applyFilters(TaskFilters filters) {
    _filters = filters;
    final current = state;
    if (current is TaskListSuccess) {
      _emitFromAllTasks(current.allTasks, isStale: current.isStale, cachedAt: current.cachedAt);
    }
  }

  TaskFilters get currentFilters => _filters;

  void _emitFromAllTasks(List<TaskItem> allTasks, {required bool isStale, DateTime? cachedAt}) {
    if (allTasks.isEmpty) {
      emit(TaskListEmpty(isStale: isStale, cachedAt: cachedAt));
      return;
    }
    emit(TaskListSuccess(
      allTasks: allTasks,
      visibleTasks: filterTasks(allTasks, _filters),
      filters: _filters,
      isStale: isStale,
      cachedAt: cachedAt,
    ));
  }

  Future<void> createTask({
    required String title,
    required String description,
    required TaskPriority priority,
    DateTime? dueDate,
  }) async {
    await _authSessionCubit.ensureValidSession();
    await _taskRepository.createTask(
      projectId: projectId,
      title: title,
      description: description,
      priority: priority,
      dueDate: dueDate,
    );
    await _fetch();
  }

  Future<void> updateTask(TaskItem task) async {
    await _authSessionCubit.ensureValidSession();
    await _taskRepository.updateTask(task);
    await _fetch();
  }

  Future<void> deleteTask(String taskId) async {
    await _authSessionCubit.ensureValidSession();
    await _taskRepository.deleteTask(taskId);
    await _fetch();
  }

  Future<void> updateStatus(String taskId, TaskStatus status) async {
    await _authSessionCubit.ensureValidSession();
    await _taskRepository.updateStatus(projectId: projectId, taskId: taskId, status: status);
    await _fetch();
  }

  Future<void> updatePriority(String taskId, TaskPriority priority) async {
    await _authSessionCubit.ensureValidSession();
    await _taskRepository.updatePriority(projectId: projectId, taskId: taskId, priority: priority);
    await _fetch();
  }

  Future<void> assignUser(String taskId, String? userId) async {
    final session = await _authSessionCubit.ensureValidSession();
    await _assignTaskUseCase(projectId: projectId, taskId: taskId, userId: userId, orgId: session.orgId);
    await _fetch();
  }

  int get pendingOpsCount => _taskRepository.pendingOpsCount;
}
