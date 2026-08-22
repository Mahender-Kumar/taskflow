class AppConstants {
  AppConstants._();

  static const mockDataAssetPath = 'assets/mock_data/taskflow_mock_data.json';

  /// A task/project title or comment body containing this exact marker
  /// forces the mock data layer to reject the mutation with a simulated
  /// validation error, so the error-handling UI can be demonstrated on
  /// demand. See README "Simulating errors".
  static const forceValidationErrorMarker = 'FORCE_VALIDATION_ERROR';

  static const secureStorageAccessTokenKey = 'auth.access_token';
  static const secureStorageRefreshTokenKey = 'auth.refresh_token';
  static const secureStorageAccessExpiresAtKey = 'auth.access_expires_at';
  static const secureStorageRefreshExpiresAtKey = 'auth.refresh_expires_at';
  static const secureStorageUserIdKey = 'auth.user_id';
  static const secureStorageOrgIdKey = 'auth.org_id';
  static const secureStorageRoleKey = 'auth.role';

  static const cachedProjectsKey = 'cache.projects';
  static const cachedTasksKeyPrefix = 'cache.tasks.'; // + projectId
  static const cachedAtSuffix = '.cached_at';

  static const pendingOpsKey = 'offline.pending_ops';

  /// Full-collection snapshots written after every mutation so
  /// created/edited/deleted projects and tasks survive an app restart
  /// instead of resetting to the bundled asset's original contents.
  static const mockDataProjectsOverrideKey = 'mock_data.projects_override';
  static const mockDataTasksOverrideKey = 'mock_data.tasks_override';
}
