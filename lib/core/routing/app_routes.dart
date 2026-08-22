class AppRoutes {
  AppRoutes._();

  static const splash = '/splash';
  static const login = '/login';
  static const register = '/register';

  static const home = '/home';
  static const projects = '/home/projects';
  static const notifications = '/home/notifications';
  static const profile = '/home/profile';

  static const projectDetailsPattern = '/projects/:projectId';
  static const createTaskPattern = '/projects/:projectId/tasks/new';
  static const taskDetailsPattern = '/projects/:projectId/tasks/:taskId';
  static const editTaskPattern = '/projects/:projectId/tasks/:taskId/edit';

  static String projectDetails(String projectId) => '/projects/$projectId';
  static String createTask(String projectId) => '/projects/$projectId/tasks/new';
  static String taskDetails(String projectId, String taskId) => '/projects/$projectId/tasks/$taskId';
  static String editTask(String projectId, String taskId) => '/projects/$projectId/tasks/$taskId/edit';
}
