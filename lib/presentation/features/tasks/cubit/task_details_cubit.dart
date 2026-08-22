import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../domain/entities/task_item.dart';
import '../../../../domain/entities/task_priority.dart';
import '../../../../domain/entities/task_status.dart';
import '../../../../domain/repositories/task_repository.dart';
import '../../../../domain/usecases/assign_task_usecase.dart';
import '../../auth/cubit/auth_session_cubit.dart';

sealed class TaskDetailsState extends Equatable {
  const TaskDetailsState();

  @override
  List<Object?> get props => [];
}

class TaskDetailsLoading extends TaskDetailsState {
  const TaskDetailsLoading();
}

class TaskDetailsSuccess extends TaskDetailsState {
  const TaskDetailsSuccess(this.task);

  final TaskItem task;

  @override
  List<Object?> get props => [task];
}

class TaskDetailsError extends TaskDetailsState {
  const TaskDetailsError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class TaskDetailsCubit extends Cubit<TaskDetailsState> {
  TaskDetailsCubit(
    this._taskRepository,
    this._assignTaskUseCase,
    this._authSessionCubit,
    this.projectId,
    this.taskId,
  ) : super(const TaskDetailsLoading());

  final TaskRepository _taskRepository;
  final AssignTaskUseCase _assignTaskUseCase;
  final AuthSessionCubit _authSessionCubit;
  final String projectId;
  final String taskId;

  Future<void> load() async {
    emit(const TaskDetailsLoading());
    try {
      await _authSessionCubit.ensureValidSession();
      // Passing `projectId` lets this be served from the offline cache
      // (reflecting any not-yet-synced offline edit) instead of always
      // reading the live mock backend regardless of connectivity.
      final task = await _taskRepository.getTask(taskId, projectId: projectId);
      emit(TaskDetailsSuccess(task));
    } on AppException catch (e) {
      emit(TaskDetailsError(e.message));
    } catch (_) {
      emit(const TaskDetailsError('Something went wrong. Please try again.'));
    }
  }

  TaskItem get _currentTask {
    final state = this.state;
    if (state is! TaskDetailsSuccess) {
      throw StateError('Task must be loaded before it can be mutated.');
    }
    return state.task;
  }

  Future<void> updateStatus(TaskStatus status) async {
    await _authSessionCubit.ensureValidSession();
    final task = await _taskRepository.updateStatus(
      projectId: _currentTask.projectId,
      taskId: taskId,
      status: status,
    );
    emit(TaskDetailsSuccess(task));
  }

  Future<void> updatePriority(TaskPriority priority) async {
    await _authSessionCubit.ensureValidSession();
    final task = await _taskRepository.updatePriority(
      projectId: _currentTask.projectId,
      taskId: taskId,
      priority: priority,
    );
    emit(TaskDetailsSuccess(task));
  }

  Future<void> assignUser(String? userId) async {
    final session = await _authSessionCubit.ensureValidSession();
    final task = await _assignTaskUseCase(
      projectId: _currentTask.projectId,
      taskId: taskId,
      userId: userId,
      orgId: session.orgId,
    );
    emit(TaskDetailsSuccess(task));
  }

  Future<void> updateDetails({required String title, required String description, DateTime? dueDate}) async {
    await _authSessionCubit.ensureValidSession();
    final updated = await _taskRepository.updateTask(
      _currentTask.copyWith(title: title, description: description, dueDate: dueDate),
    );
    emit(TaskDetailsSuccess(updated));
  }

  Future<void> delete() async {
    await _authSessionCubit.ensureValidSession();
    await _taskRepository.deleteTask(taskId);
  }
}
