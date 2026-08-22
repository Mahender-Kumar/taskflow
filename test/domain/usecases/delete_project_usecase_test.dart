import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:taskflow/core/errors/exceptions.dart';
import 'package:taskflow/domain/entities/org_role.dart';
import 'package:taskflow/domain/repositories/project_repository.dart';
import 'package:taskflow/domain/usecases/delete_project_usecase.dart';

import '../../helpers/mocktail_fallbacks.dart';

class _MockProjectRepository extends Mock implements ProjectRepository {}

void main() {
  late _MockProjectRepository repository;
  late DeleteProjectUseCase useCase;

  setUpAll(registerCommonFallbackValues);

  setUp(() {
    repository = _MockProjectRepository();
    useCase = DeleteProjectUseCase(repository);
  });

  test('an org_admin can delete a project', () async {
    when(() => repository.deleteProject('proj_1', requesterRole: OrgRole.orgAdmin)).thenAnswer((_) async {});

    await useCase(projectId: 'proj_1', requesterRole: OrgRole.orgAdmin);

    verify(() => repository.deleteProject('proj_1', requesterRole: OrgRole.orgAdmin)).called(1);
  });

  test('a member is blocked before the repository is ever called', () async {
    await expectLater(
      () => useCase(projectId: 'proj_1', requesterRole: OrgRole.member),
      throwsA(isA<ForbiddenException>()),
    );

    verifyNever(() => repository.deleteProject(any(), requesterRole: any(named: 'requesterRole')));
  });
}
