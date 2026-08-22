import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../domain/entities/task_item.dart';
import '../../../../domain/entities/task_priority.dart';
import '../../../../domain/repositories/task_repository.dart';
import '../../auth/cubit/auth_session_cubit.dart';

sealed class CreateEditTaskState extends Equatable {
  const CreateEditTaskState();

  @override
  List<Object?> get props => [];
}

class CreateEditTaskIdle extends CreateEditTaskState {
  const CreateEditTaskIdle();
}

class CreateEditTaskSubmitting extends CreateEditTaskState {
  const CreateEditTaskSubmitting();
}

class CreateEditTaskSuccess extends CreateEditTaskState {
  const CreateEditTaskSuccess(this.task);

  final TaskItem task;

  @override
  List<Object?> get props => [task];
}

class CreateEditTaskFailure extends CreateEditTaskState {
  const CreateEditTaskFailure(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class CreateEditTaskCubit extends Cubit<CreateEditTaskState> {
  CreateEditTaskCubit(this._taskRepository, this._authSessionCubit, this.projectId, {this.existing})
      : super(const CreateEditTaskIdle());

  final TaskRepository _taskRepository;
  final AuthSessionCubit _authSessionCubit;
  final String projectId;
  final TaskItem? existing;

  bool get isEdit => existing != null;

  Future<void> submit({
    required String title,
    required String description,
    required TaskPriority priority,
    DateTime? dueDate,
  }) async {
    emit(const CreateEditTaskSubmitting());
    try {
      await _authSessionCubit.ensureValidSession();
      final TaskItem result;
      if (existing != null) {
        result = await _taskRepository.updateTask(
          existing!.copyWith(title: title, description: description, priority: priority, dueDate: dueDate),
        );
      } else {
        result = await _taskRepository.createTask(
          projectId: projectId,
          title: title,
          description: description,
          priority: priority,
          dueDate: dueDate,
        );
      }
      emit(CreateEditTaskSuccess(result));
    } on AppException catch (e) {
      emit(CreateEditTaskFailure(e.message));
    } catch (_) {
      emit(const CreateEditTaskFailure('Something went wrong. Please try again.'));
    }
  }
}
