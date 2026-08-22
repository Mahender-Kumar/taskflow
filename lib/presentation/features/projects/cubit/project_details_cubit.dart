import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../domain/entities/project.dart';
import '../../../../domain/repositories/project_repository.dart';
import '../../auth/cubit/auth_session_cubit.dart';

sealed class ProjectDetailsState extends Equatable {
  const ProjectDetailsState();

  @override
  List<Object?> get props => [];
}

class ProjectDetailsLoading extends ProjectDetailsState {
  const ProjectDetailsLoading();
}

class ProjectDetailsSuccess extends ProjectDetailsState {
  const ProjectDetailsSuccess(this.project);

  final Project project;

  @override
  List<Object?> get props => [project];
}

class ProjectDetailsError extends ProjectDetailsState {
  const ProjectDetailsError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class ProjectDetailsCubit extends Cubit<ProjectDetailsState> {
  ProjectDetailsCubit(this._projectRepository, this._authSessionCubit, this.projectId)
      : super(const ProjectDetailsLoading());

  final ProjectRepository _projectRepository;
  final AuthSessionCubit _authSessionCubit;
  final String projectId;

  Future<void> load() async {
    emit(const ProjectDetailsLoading());
    try {
      await _authSessionCubit.ensureValidSession();
      final project = await _projectRepository.getProject(projectId);
      emit(ProjectDetailsSuccess(project));
    } on AppException catch (e) {
      emit(ProjectDetailsError(e.message));
    } catch (_) {
      emit(const ProjectDetailsError('Something went wrong. Please try again.'));
    }
  }
}
