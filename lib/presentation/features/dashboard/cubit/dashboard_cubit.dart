import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../domain/entities/task_status.dart';
import '../../../../domain/repositories/project_repository.dart';
import '../../../../domain/repositories/task_repository.dart';
import '../../auth/cubit/auth_session_cubit.dart';

sealed class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardLoading extends DashboardState {
  const DashboardLoading();
}

class DashboardSuccess extends DashboardState {
  const DashboardSuccess({
    required this.userName,
    required this.projectCount,
    required this.totalTaskCount,
    required this.myOpenTaskCount,
  });

  final String userName;
  final int projectCount;
  final int totalTaskCount;
  final int myOpenTaskCount;

  @override
  List<Object?> get props => [userName, projectCount, totalTaskCount, myOpenTaskCount];
}

class DashboardError extends DashboardState {
  const DashboardError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

/// A lightweight summary for the Home/Dashboard screen — not itself a
/// required deep feature, so it's kept simple: counts derived from the same
/// project/task repositories the rest of the app already uses.
class DashboardCubit extends Cubit<DashboardState> {
  DashboardCubit(this._projectRepository, this._taskRepository, this._authSessionCubit)
      : super(const DashboardLoading()) {
    load();
  }

  final ProjectRepository _projectRepository;
  final TaskRepository _taskRepository;
  final AuthSessionCubit _authSessionCubit;

  Future<void> load() async {
    emit(const DashboardLoading());
    try {
      final session = await _authSessionCubit.ensureValidSession();
      final projects = await _projectRepository.getProjects(orgId: session.orgId);

      var totalTasks = 0;
      var myOpenTasks = 0;
      for (final project in projects.data) {
        final tasks = await _taskRepository.getTasks(projectId: project.id);
        totalTasks += tasks.data.length;
        myOpenTasks += tasks.data
            .where((t) => t.assigneeId == session.user.id && t.status != TaskStatus.done)
            .length;
      }

      emit(DashboardSuccess(
        userName: session.user.name,
        projectCount: projects.data.length,
        totalTaskCount: totalTasks,
        myOpenTaskCount: myOpenTasks,
      ));
    } on AppException catch (e) {
      emit(DashboardError(e.message));
    } catch (_) {
      emit(const DashboardError('Something went wrong. Please try again.'));
    }
  }
}
