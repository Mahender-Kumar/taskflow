import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../core/errors/exceptions.dart';
import '../../domain/entities/task_priority.dart';
import '../../domain/entities/task_status.dart';
import '../models/auth_mock_models.dart';
import '../models/comment_model.dart';
import '../models/notification_model.dart';
import '../models/org_member_model.dart';
import '../models/organization_model.dart';
import '../models/project_model.dart';
import '../models/task_model.dart';
import '../models/user_model.dart';

/// Centralized "data source" for the bundled mock JSON asset (Task 07).
///
/// This class only knows how to read the asset once and mutate an in-memory
/// copy of it (create/update/delete) so that a session's changes are
/// visible for its lifetime, exactly the way a REST backend would hold
/// state — it does NOT know about caching, offline mode, simulated network
/// delay, or authorization; those are the repository layer's job, which is
/// what keeps this class swappable for a real HTTP client later.
class MockDataSource {
  MockDataSource(this._prefs);

  final SharedPreferences _prefs;

  bool _loaded = false;
  final Completer<void> _loadCompleter = Completer<void>();

  late List<OrganizationModel> _organizations;
  late List<UserModel> _users;
  late List<OrgMemberModel> _orgMembers;
  late List<ProjectModel> _projects;
  late List<TaskModel> _tasks;
  late List<CommentModel> _comments;
  late List<NotificationModel> _notifications;
  late List<MockTestCredential> _testCredentials;
  late MockLoginResponse _mockLoginResponse;

  int _projectSeq = 2000;
  int _taskSeq = 9000;

  Future<void> ensureLoaded() async {
    if (_loaded) return _loadCompleter.future;
    _loaded = true;
    final raw = await rootBundle.loadString(AppConstants.mockDataAssetPath);
    final json = jsonDecode(raw) as Map<String, dynamic>;

    _organizations = (json['organizations'] as List)
        .map((e) => OrganizationModel.fromJson(e as Map<String, dynamic>))
        .toList();
    _users = (json['users'] as List).map((e) => UserModel.fromJson(e as Map<String, dynamic>)).toList();
    _orgMembers = (json['org_members'] as List)
        .map((e) => OrgMemberModel.fromJson(e as Map<String, dynamic>))
        .toList();
    _projects =
        (json['projects'] as List).map((e) => ProjectModel.fromJson(e as Map<String, dynamic>)).toList();
    _tasks = (json['tasks'] as List).map((e) => TaskModel.fromJson(e as Map<String, dynamic>)).toList();
    _comments =
        (json['comments'] as List).map((e) => CommentModel.fromJson(e as Map<String, dynamic>)).toList();
    _notifications = (json['notifications'] as List)
        .map((e) => NotificationModel.fromJson(e as Map<String, dynamic>))
        .toList();

    final authMock = json['auth_mock'] as Map<String, dynamic>;
    _testCredentials = (authMock['test_credentials'] as List)
        .map((e) => MockTestCredential.fromJson(e as Map<String, dynamic>))
        .toList();
    _mockLoginResponse =
        MockLoginResponse.fromJson(authMock['mock_login_response'] as Map<String, dynamic>);

    _restorePersistedOverrides();
    _loadCompleter.complete();
  }

  /// Overlays projects/tasks with whatever was last persisted by
  /// [_persistProjects]/[_persistTasks], so creates/edits/deletes from a
  /// previous run survive an app restart instead of resetting to the
  /// bundled asset's original contents every time.
  void _restorePersistedOverrides() {
    final persistedProjects = _prefs.getString(AppConstants.mockDataProjectsOverrideKey);
    if (persistedProjects != null) {
      _projects = (jsonDecode(persistedProjects) as List)
          .map((e) => ProjectModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    final persistedTasks = _prefs.getString(AppConstants.mockDataTasksOverrideKey);
    if (persistedTasks != null) {
      _tasks = (jsonDecode(persistedTasks) as List)
          .map((e) => TaskModel.fromJson(e as Map<String, dynamic>))
          .toList();
    }

    // Keep id counters ahead of anything restored so newly created items in
    // this session never collide with ids minted in a previous one.
    for (final p in _projects) {
      final n = int.tryParse(p.id.replaceFirst('proj_', ''));
      if (n != null && n >= _projectSeq) _projectSeq = n + 1;
    }
    for (final t in _tasks) {
      final n = int.tryParse(t.id.replaceFirst('task_', ''));
      if (n != null && n >= _taskSeq) _taskSeq = n + 1;
    }
  }

  /// Fire-and-forget by design: callers stay synchronous (matching a
  /// backend that would persist a write before responding, without the
  /// mock layer needing async signatures throughout the repository layer).
  void _persistProjects() {
    unawaited(_prefs.setString(
      AppConstants.mockDataProjectsOverrideKey,
      jsonEncode(_projects.map((p) => p.toJson()).toList()),
    ));
  }

  void _persistTasks() {
    unawaited(_prefs.setString(
      AppConstants.mockDataTasksOverrideKey,
      jsonEncode(_tasks.map((t) => t.toJson()).toList()),
    ));
  }

  void _assertNotForcedValidation(String value, String field) {
    if (value.trim() == AppConstants.forceValidationErrorMarker) {
      throw ValidationException(
        'Simulated validation error: $field may not be "${AppConstants.forceValidationErrorMarker}".',
      );
    }
  }

  // ---------------------------------------------------------------- auth --

  MockTestCredential? findCredential(String email, String password) {
    for (final c in _testCredentials) {
      if (c.email.toLowerCase() == email.toLowerCase() && c.password == password) return c;
    }
    return null;
  }

  UserModel? findUserByEmail(String email) {
    for (final u in _users) {
      if (u.email.toLowerCase() == email.toLowerCase()) return u;
    }
    return null;
  }

  UserModel? findUserById(String id) {
    for (final u in _users) {
      if (u.id == id) return u;
    }
    return null;
  }

  MockLoginResponse get mockLoginResponse => _mockLoginResponse;

  // ------------------------------------------------------------ org data --

  List<OrganizationModel> getOrganizations() => List.unmodifiable(_organizations);

  List<OrgMemberModel> getOrgMembers(String orgId) =>
      _orgMembers.where((m) => m.orgId == orgId).toList(growable: false);

  OrgMemberModel? findOrgMember(String orgId, String userId) {
    for (final m in _orgMembers) {
      if (m.orgId == orgId && m.userId == userId) return m;
    }
    return null;
  }

  // ------------------------------------------------------------ projects --

  List<ProjectModel> getProjects(String orgId) =>
      _projects.where((p) => p.orgId == orgId).toList(growable: false);

  ProjectModel getProject(String id) {
    return _projects.firstWhere(
      (p) => p.id == id,
      orElse: () => throw NotFoundException('Simulated 404 — project "$id" was not found.'),
    );
  }

  ProjectModel createProject({required String orgId, required String name, required String description}) {
    _assertNotForcedValidation(name, 'Project name');
    if (name.trim().isEmpty) {
      throw const ValidationException('Project name is required.');
    }
    final project = ProjectModel(
      id: 'proj_${_projectSeq++}',
      orgId: orgId,
      name: name.trim(),
      description: description.trim(),
      taskCount: 0,
      status: 'active',
      createdAt: DateTime.now(),
    );
    _projects.add(project);
    _persistProjects();
    return project;
  }

  ProjectModel updateProject(ProjectModel project) {
    _assertNotForcedValidation(project.name, 'Project name');
    if (project.name.trim().isEmpty) {
      throw const ValidationException('Project name is required.');
    }
    final index = _projects.indexWhere((p) => p.id == project.id);
    if (index == -1) {
      throw NotFoundException('Simulated 404 — project "${project.id}" was not found.');
    }
    _projects[index] = project;
    _persistProjects();
    return project;
  }

  void deleteProject(String id) {
    final index = _projects.indexWhere((p) => p.id == id);
    if (index == -1) {
      throw NotFoundException('Simulated 404 — project "$id" was not found.');
    }
    _projects.removeAt(index);
    _tasks.removeWhere((t) => t.projectId == id);
    _persistProjects();
    _persistTasks();
  }

  // --------------------------------------------------------------- tasks --

  List<TaskModel> getTasks(String projectId) =>
      _tasks.where((t) => t.projectId == projectId).toList(growable: false);

  TaskModel getTask(String id) {
    return _tasks.firstWhere(
      (t) => t.id == id,
      orElse: () => throw NotFoundException('Simulated 404 — task "$id" was not found.'),
    );
  }

  TaskModel createTask({
    required String projectId,
    required String title,
    required String description,
    required TaskPriority priority,
    DateTime? dueDate,
  }) {
    _assertNotForcedValidation(title, 'Task title');
    if (title.trim().isEmpty) {
      throw const ValidationException('Task title is required.');
    }
    // Confirms the parent project exists (404s otherwise).
    getProject(projectId);

    final task = TaskModel(
      id: 'task_${_taskSeq++}',
      projectId: projectId,
      title: title.trim(),
      description: description.trim(),
      status: TaskStatus.todo,
      priority: priority,
      assigneeId: null,
      dueDate: dueDate,
      createdAt: DateTime.now(),
    );
    _tasks.add(task);
    _bumpProjectTaskCount(projectId, 1);
    _persistTasks();
    _persistProjects();
    return task;
  }

  TaskModel updateTask(TaskModel task) {
    _assertNotForcedValidation(task.title, 'Task title');
    if (task.title.trim().isEmpty) {
      throw const ValidationException('Task title is required.');
    }
    final index = _tasks.indexWhere((t) => t.id == task.id);
    if (index == -1) {
      throw NotFoundException('Simulated 404 — task "${task.id}" was not found.');
    }
    _tasks[index] = task;
    _persistTasks();
    return task;
  }

  void deleteTask(String id) {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index == -1) {
      throw NotFoundException('Simulated 404 — task "$id" was not found.');
    }
    final projectId = _tasks[index].projectId;
    _tasks.removeAt(index);
    _bumpProjectTaskCount(projectId, -1);
    _persistTasks();
    _persistProjects();
  }

  TaskModel updateStatus(String id, TaskStatus status) {
    final current = getTask(id);
    return updateTask(TaskModel.fromEntity(current.toEntity().copyWith(status: status)));
  }

  TaskModel updatePriority(String id, TaskPriority priority) {
    final current = getTask(id);
    return updateTask(TaskModel.fromEntity(current.toEntity().copyWith(priority: priority)));
  }

  TaskModel setAssignee(String id, String? userId) {
    final current = getTask(id);
    return updateTask(TaskModel.fromEntity(current.toEntity().copyWith(assigneeId: userId)));
  }

  void _bumpProjectTaskCount(String projectId, int delta) {
    final index = _projects.indexWhere((p) => p.id == projectId);
    if (index == -1) return;
    final updated = _projects[index].toEntity().copyWith(taskCount: _projects[index].toEntity().taskCount + delta);
    _projects[index] = ProjectModel.fromEntity(updated);
  }

  // -------------------------------------------------------------- comments (parsed, not exposed further) --

  List<CommentModel> getCommentsForTask(String taskId) =>
      _comments.where((c) => c.taskId == taskId).toList(growable: false);

  // --------------------------------------------------------- notifications --

  List<NotificationModel> getNotificationsForUser(String userId) =>
      _notifications.where((n) => n.userId == userId).toList(growable: false);

  void markNotificationRead(String id) {
    final index = _notifications.indexWhere((n) => n.id == id);
    if (index == -1) {
      throw NotFoundException('Simulated 404 — notification "$id" was not found.');
    }
    final n = _notifications[index];
    _notifications[index] = NotificationModel(
      id: n.id,
      userId: n.userId,
      type: n.type,
      taskId: n.taskId,
      message: n.message,
      read: true,
      createdAt: n.createdAt,
    );
  }
}
