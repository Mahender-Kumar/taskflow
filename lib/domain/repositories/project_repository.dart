import '../entities/cached.dart';
import '../entities/org_role.dart';
import '../entities/project.dart';

/// Reads/writes projects against the mock data layer. The interface is
/// intentionally HTTP-shaped (a real implementation backed by `dio`/`http`
/// could satisfy this same contract) so nothing above this layer needs to
/// change if the mock backend were swapped for a live one.
abstract class ProjectRepository {
  /// Returns projects scoped to [orgId]. When the device is in simulated
  /// offline mode, returns the last cached copy instead (with
  /// [Cached.isStale] set to true) rather than hitting the mock datasource.
  Future<Cached<List<Project>>> getProjects({required String orgId});

  Future<Project> getProject(String id);

  Future<Project> createProject({
    required String orgId,
    required String name,
    required String description,
  });

  Future<Project> updateProject(Project project);

  /// Only `OrgRole.orgAdmin` may delete a project. [requesterRole] is
  /// re-checked here (not just in the UI) so a non-admin cannot bypass the
  /// restriction via a direct action/deep link.
  Future<void> deleteProject(String id, {required OrgRole requesterRole});
}
