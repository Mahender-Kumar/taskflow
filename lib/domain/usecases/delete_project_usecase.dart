import '../../core/errors/exceptions.dart';
import '../entities/org_role.dart';
import '../repositories/project_repository.dart';

/// Only an `org_admin` may delete a project (Task 03 authorization). The
/// check happens here — independent of whatever the UI chose to show or
/// hide — so a non-admin cannot bypass it via a direct action or deep link.
/// `ProjectRepositoryImpl.deleteProject` re-checks the same rule, standing
/// in for the enforcement a real backend would perform.
class DeleteProjectUseCase {
  DeleteProjectUseCase(this._repository);

  final ProjectRepository _repository;

  Future<void> call({required String projectId, required OrgRole requesterRole}) {
    if (requesterRole != OrgRole.orgAdmin) {
      throw const ForbiddenException('Only an organization admin can delete a project.');
    }
    return _repository.deleteProject(projectId, requesterRole: requesterRole);
  }
}
