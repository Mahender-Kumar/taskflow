import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/errors/exceptions.dart';
import 'package:taskflow/domain/entities/cached.dart';
import 'package:taskflow/domain/entities/project.dart';
import 'package:taskflow/domain/repositories/project_repository.dart';
import 'package:taskflow/domain/usecases/delete_project_usecase.dart';
import 'package:taskflow/presentation/features/projects/cubit/project_list_cubit.dart';

import '../../helpers/fake_auth_session.dart';

class _MockProjectRepository extends Mock implements ProjectRepository {}

class _MockDeleteProjectUseCase extends Mock implements DeleteProjectUseCase {}

Project _project(String id) => Project(
      id: id,
      orgId: 'org_a1b2c3',
      name: 'Project $id',
      description: '',
      taskCount: 0,
      status: 'active',
      createdAt: DateTime(2026, 1, 1),
    );

void main() {
  late _MockProjectRepository projectRepository;
  late _MockDeleteProjectUseCase deleteProjectUseCase;
  late final auth = buildAuthenticatedSession();

  setUp(() {
    projectRepository = _MockProjectRepository();
    deleteProjectUseCase = _MockDeleteProjectUseCase();
  });

  blocTest<ProjectListCubit, ProjectListState>(
    'load() emits [Loading, Success] when projects are returned',
    setUp: () => when(() => projectRepository.getProjects(orgId: 'org_a1b2c3')).thenAnswer(
      (_) async => Cached(data: [_project('1'), _project('2')], isStale: false),
    ),
    build: () => ProjectListCubit(projectRepository, auth.cubit, deleteProjectUseCase),
    act: (cubit) => cubit.load(),
    expect: () => [
      const ProjectListLoading(),
      isA<ProjectListSuccess>().having((s) => s.projects.length, 'projects.length', 2),
    ],
  );

  blocTest<ProjectListCubit, ProjectListState>(
    'load() emits [Loading, Empty] when the org has no projects',
    setUp: () => when(() => projectRepository.getProjects(orgId: 'org_a1b2c3'))
        .thenAnswer((_) async => const Cached(data: [], isStale: false)),
    build: () => ProjectListCubit(projectRepository, auth.cubit, deleteProjectUseCase),
    act: (cubit) => cubit.load(),
    expect: () => [const ProjectListLoading(), isA<ProjectListEmpty>()],
  );

  blocTest<ProjectListCubit, ProjectListState>(
    'load() emits [Loading, Error] when the repository throws',
    setUp: () => when(() => projectRepository.getProjects(orgId: 'org_a1b2c3'))
        .thenThrow(const TimeoutException('Simulated network timeout.')),
    build: () => ProjectListCubit(projectRepository, auth.cubit, deleteProjectUseCase),
    act: (cubit) => cubit.load(),
    expect: () => [const ProjectListLoading(), const ProjectListError('Simulated network timeout.')],
  );

  blocTest<ProjectListCubit, ProjectListState>(
    'refresh() re-fetches without emitting a Loading state first',
    setUp: () => when(() => projectRepository.getProjects(orgId: 'org_a1b2c3'))
        .thenAnswer((_) async => Cached(data: [_project('1')], isStale: false)),
    build: () => ProjectListCubit(projectRepository, auth.cubit, deleteProjectUseCase),
    act: (cubit) => cubit.refresh(),
    expect: () => [isA<ProjectListSuccess>()],
  );

  test('deleteProject delegates to DeleteProjectUseCase with the requester role', () async {
    when(() => projectRepository.getProjects(orgId: 'org_a1b2c3'))
        .thenAnswer((_) async => const Cached(data: [], isStale: false));
    when(() => deleteProjectUseCase(projectId: 'proj_1', requesterRole: auth.session.role))
        .thenAnswer((_) async {});

    final cubit = ProjectListCubit(projectRepository, auth.cubit, deleteProjectUseCase);
    await cubit.deleteProject('proj_1');

    verify(() => deleteProjectUseCase(projectId: 'proj_1', requesterRole: auth.session.role)).called(1);
    await cubit.close();
  });
}
