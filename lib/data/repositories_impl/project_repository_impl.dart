import '../../core/errors/exceptions.dart';
import '../../core/network/simulated_network.dart';
import '../../domain/entities/cached.dart';
import '../../domain/entities/org_role.dart';
import '../../domain/entities/project.dart';
import '../../domain/repositories/connectivity_repository.dart';
import '../../domain/repositories/project_repository.dart';
import '../datasources/cache_local_datasource.dart';
import '../datasources/mock_data_source.dart';
import '../models/project_model.dart';

class ProjectRepositoryImpl implements ProjectRepository {
  ProjectRepositoryImpl(
    this._dataSource,
    this._cache,
    this._connectivity,
    this._simulatedNetwork,
  );

  final MockDataSource _dataSource;
  final CacheLocalDataSource _cache;
  final ConnectivityRepository _connectivity;
  final SimulatedNetwork _simulatedNetwork;

  @override
  Future<Cached<List<Project>>> getProjects({required String orgId}) async {
    if (_connectivity.isOffline) {
      final cached = _cache.readProjects(orgId);
      if (cached == null) {
        throw const OfflineNoCacheException(
          "You're offline and your projects haven't been loaded yet. "
          'Go online once to load them, then you can view them offline.',
        );
      }
      final projects = cached.items
          .map((e) => ProjectModel.fromJson(e as Map<String, dynamic>).toEntity())
          .toList();
      return Cached(data: projects, isStale: true, cachedAt: cached.cachedAt);
    }

    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();
      final models = _dataSource.getProjects(orgId);
      await _cache.saveProjects(orgId, models.map((m) => m.toJson()).toList());
      return Cached(data: models.map((m) => m.toEntity()).toList(), isStale: false, cachedAt: DateTime.now());
    });
  }

  @override
  Future<Project> getProject(String id) {
    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();
      return _dataSource.getProject(id).toEntity();
    });
  }

  @override
  Future<Project> createProject({
    required String orgId,
    required String name,
    required String description,
  }) {
    _assertOnline('create a project');
    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();
      final created = _dataSource.createProject(orgId: orgId, name: name, description: description).toEntity();
      await _refreshProjectsCache(orgId);
      return created;
    });
  }

  @override
  Future<Project> updateProject(Project project) {
    _assertOnline('edit a project');
    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();
      final updated = _dataSource.updateProject(ProjectModel.fromEntity(project)).toEntity();
      await _refreshProjectsCache(project.orgId);
      return updated;
    });
  }

  @override
  Future<void> deleteProject(String id, {required OrgRole requesterRole}) {
    if (requesterRole != OrgRole.orgAdmin) {
      throw const ForbiddenException('Only an organization admin can delete a project.');
    }
    _assertOnline('delete a project');
    return _simulatedNetwork.run(() async {
      await _dataSource.ensureLoaded();
      final orgId = _dataSource.getProject(id).orgId;
      _dataSource.deleteProject(id);
      await _refreshProjectsCache(orgId);
    });
  }

  /// Keeps the offline cache from ever going stale relative to an online
  /// mutation — without this, flipping to offline right after creating,
  /// editing, or deleting a project would still show the pre-mutation
  /// snapshot, since the cache was otherwise only refreshed by a full
  /// `getProjects()` fetch.
  Future<void> _refreshProjectsCache(String orgId) async {
    final models = _dataSource.getProjects(orgId);
    await _cache.saveProjects(orgId, models.map((m) => m.toJson()).toList());
  }

  void _assertOnline(String action) {
    if (_connectivity.isOffline) {
      throw OfflineNoCacheException(
        "You're offline — $action requires a connection. (Task edits queue and sync automatically; project changes do not.)",
      );
    }
  }
}
