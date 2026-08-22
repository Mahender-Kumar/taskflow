import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/core/network/debug_settings_store.dart';
import 'package:taskflow/core/network/simulated_network.dart';
import 'package:taskflow/data/datasources/cache_local_datasource.dart';
import 'package:taskflow/data/datasources/mock_data_source.dart';
import 'package:taskflow/data/datasources/pending_ops_local_datasource.dart';
import 'package:taskflow/data/repositories_impl/connectivity_repository_impl.dart';
import 'package:taskflow/data/repositories_impl/task_repository_impl.dart';
import 'package:taskflow/domain/entities/task_priority.dart';
import 'package:taskflow/domain/entities/task_status.dart';

/// Wires up the REAL data layer (no mocks) the same way `injector.dart`
/// does, so these tests exercise the actual online/offline/cache
/// interaction rather than a stubbed approximation of it. Returns the
/// repository alongside the SAME `ConnectivityRepositoryImpl` instance it
/// was built with, so a test can flip online/offline through the identical
/// object the repository reads from (a fresh, second `DebugSettingsStore`
/// wrapping the same prefs would not be seen by the repository, since its
/// `offline` flag is cached in memory, not re-read from prefs on access).
({TaskRepositoryImpl repo, ConnectivityRepositoryImpl connectivity}) _buildRealRepository(SharedPreferences prefs) {
  final debugSettings = DebugSettingsStore(prefs)..load();
  final dataSource = MockDataSource(prefs);
  final cache = CacheLocalDataSource(prefs);
  final pendingOps = PendingOpsLocalDataSource(prefs);
  final connectivity = ConnectivityRepositoryImpl(debugSettings);
  final network = SimulatedNetwork(debugSettings);
  return (
    repo: TaskRepositoryImpl(dataSource, cache, pendingOps, connectivity, network),
    connectivity: connectivity,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a status change made while online is not lost when immediately going offline', () async {
    final prefs = await SharedPreferences.getInstance();
    final (:repo, :connectivity) = _buildRealRepository(prefs);

    // Prime the offline cache the way the UI would: load the list once
    // while online.
    await repo.getTasks(projectId: 'proj_1001');

    // Change status while still online.
    await repo.updateStatus(projectId: 'proj_1001', taskId: 'task_2004', status: TaskStatus.done);

    // Now go offline and re-fetch — must reflect the change just made, not
    // the pre-edit snapshot from the priming fetch above.
    await connectivity.setOffline(true);

    final offlineResult = await repo.getTasks(projectId: 'proj_1001');
    final task = offlineResult.data.firstWhere((t) => t.id == 'task_2004');

    expect(task.status, TaskStatus.done);
    expect(offlineResult.isStale, isTrue);
  });

  test('a full task edit made while online is not lost when immediately going offline', () async {
    final prefs = await SharedPreferences.getInstance();
    final (:repo, :connectivity) = _buildRealRepository(prefs);

    final initial = await repo.getTask('task_2004');
    await repo.getTasks(projectId: 'proj_1001');
    await repo.updateTask(initial.copyWith(title: 'Renamed while online', priority: TaskPriority.low));

    await connectivity.setOffline(true);

    final offlineResult = await repo.getTasks(projectId: 'proj_1001');
    final task = offlineResult.data.firstWhere((t) => t.id == 'task_2004');

    expect(task.title, 'Renamed while online');
    expect(task.priority, TaskPriority.low);
  });

  test('editing a task while offline queues it and applies once back online', () async {
    final prefs = await SharedPreferences.getInstance();
    final (:repo, :connectivity) = _buildRealRepository(prefs);

    // Prime the cache first — offline edits need a cached copy to apply to.
    await repo.getTasks(projectId: 'proj_1001');
    final task = await repo.getTask('task_2004');

    await connectivity.setOffline(true);

    final edited = await repo.updateTask(task.copyWith(title: 'Renamed while offline'));
    expect(edited.title, 'Renamed while offline');
    expect(repo.pendingOpsCount, 1);

    // Still offline: the cached list should show the optimistic edit.
    final offlineResult = await repo.getTasks(projectId: 'proj_1001');
    expect(offlineResult.data.firstWhere((t) => t.id == 'task_2004').title, 'Renamed while offline');

    // Back online: syncing should apply it for real and clear the queue.
    await connectivity.setOffline(false);
    final synced = await repo.syncPendingOps();
    expect(synced, 1);
    expect(repo.pendingOpsCount, 0);

    final persisted = await repo.getTask('task_2004');
    expect(persisted.title, 'Renamed while offline');
  });
}
