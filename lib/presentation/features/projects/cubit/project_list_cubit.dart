import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/exceptions.dart';
import '../../../../domain/entities/project.dart';
import '../../../../domain/repositories/project_repository.dart';
import '../../../../domain/usecases/delete_project_usecase.dart';
import '../../auth/cubit/auth_session_cubit.dart';

sealed class ProjectListState extends Equatable {
  const ProjectListState();

  @override
  List<Object?> get props => [];
}

class ProjectListInitial extends ProjectListState {
  const ProjectListInitial();
}

class ProjectListLoading extends ProjectListState {
  const ProjectListLoading();
}

class ProjectListSuccess extends ProjectListState {
  const ProjectListSuccess({required this.projects, required this.isStale, this.cachedAt});

  final List<Project> projects;
  final bool isStale;
  final DateTime? cachedAt;

  @override
  List<Object?> get props => [projects, isStale, cachedAt];
}

class ProjectListEmpty extends ProjectListState {
  const ProjectListEmpty({required this.isStale, this.cachedAt});

  final bool isStale;
  final DateTime? cachedAt;

  @override
  List<Object?> get props => [isStale, cachedAt];
}

class ProjectListError extends ProjectListState {
  const ProjectListError(this.message);

  final String message;

  @override
  List<Object?> get props => [message];
}

class ProjectListCubit extends Cubit<ProjectListState> {
  ProjectListCubit(this._projectRepository, this._authSessionCubit, this._deleteProjectUseCase)
      : super(const ProjectListInitial());

  final ProjectRepository _projectRepository;
  final AuthSessionCubit _authSessionCubit;
  final DeleteProjectUseCase _deleteProjectUseCase;

  Future<void> load() async {
    emit(const ProjectListLoading());
    await _fetch();
  }

  /// Used by pull-to-refresh: re-fetches without dropping back to the
  /// full-screen loading state, so `RefreshIndicator`'s own spinner is the
  /// only loading affordance the user sees.
  Future<void> refresh() => _fetch();

  Future<void> _fetch() async {
    try {
      final session = await _authSessionCubit.ensureValidSession();
      final result = await _projectRepository.getProjects(orgId: session.orgId);
      if (result.data.isEmpty) {
        emit(ProjectListEmpty(isStale: result.isStale, cachedAt: result.cachedAt));
      } else {
        emit(ProjectListSuccess(projects: result.data, isStale: result.isStale, cachedAt: result.cachedAt));
      }
    } on AppException catch (e) {
      emit(ProjectListError(e.message));
    } catch (_) {
      emit(const ProjectListError('Something went wrong. Please try again.'));
    }
  }

  /// Mutation methods intentionally let exceptions propagate — the calling
  /// screen shows them as a snackbar without discarding the currently
  /// loaded list (unlike a read failure, which does replace it).
  Future<void> createProject({required String name, required String description}) async {
    final session = await _authSessionCubit.ensureValidSession();
    await _projectRepository.createProject(orgId: session.orgId, name: name, description: description);
    await _fetch();
  }

  Future<void> updateProject(Project project) async {
    await _authSessionCubit.ensureValidSession();
    await _projectRepository.updateProject(project);
    await _fetch();
  }

  Future<void> deleteProject(String id) async {
    final session = await _authSessionCubit.ensureValidSession();
    await _deleteProjectUseCase(projectId: id, requesterRole: session.role);
    await _fetch();
  }
}
