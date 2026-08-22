import '../../core/errors/exceptions.dart';
import '../entities/task_item.dart';
import '../repositories/org_member_repository.dart';
import '../repositories/task_repository.dart';

/// Assigns (or unassigns, when [userId] is null) a user to a task, enforcing
/// that the target user actually belongs to the task's organization
/// (Task 05) — validated here in the business-logic layer, not merely by
/// filtering the picker list in the UI.
class AssignTaskUseCase {
  AssignTaskUseCase(this._taskRepository, this._orgMemberRepository);

  final TaskRepository _taskRepository;
  final OrgMemberRepository _orgMemberRepository;

  Future<TaskItem> call({
    required String projectId,
    required String taskId,
    required String? userId,
    required String orgId,
  }) async {
    if (userId != null) {
      final belongsToOrg = await _orgMemberRepository.isUserInOrg(userId: userId, orgId: orgId);
      if (!belongsToOrg) {
        throw const ValidationException(
          'That user does not belong to this organization and cannot be assigned.',
        );
      }
    }
    return _taskRepository.setAssignee(projectId: projectId, taskId: taskId, userId: userId);
  }
}
