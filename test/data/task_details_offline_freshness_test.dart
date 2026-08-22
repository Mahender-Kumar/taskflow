import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/core/network/debug_settings_store.dart';
import 'package:taskflow/core/network/simulated_network.dart';
import 'package:taskflow/data/datasources/cache_local_datasource.dart';
import 'package:taskflow/data/datasources/mock_data_source.dart';
import 'package:taskflow/data/datasources/pending_ops_local_datasource.dart';
import 'package:taskflow/data/repositories_impl/connectivity_repository_impl.dart';
import 'package:taskflow/data/repositories_impl/task_repository_impl.dart';
import 'package:taskflow/domain/entities/task_status.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'getTask(id, projectId: ...) reflects an offline edit not yet synced, '
    'instead of bypassing the cache and returning the pre-edit value',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final debugSettings = DebugSettingsStore(prefs)..load();
      final dataSource = MockDataSource(prefs);
      final cache = CacheLocalDataSource(prefs);
      final pendingOps = PendingOpsLocalDataSource(prefs);
      final connectivity = ConnectivityRepositoryImpl(debugSettings);
      final network = SimulatedNetwork(debugSettings);
      final repo = TaskRepositoryImpl(dataSource, cache, pendingOps, connectivity, network);

      // Prime the cache, then go offline and make a quick-action edit — the
      // same thing the Task List / Task Details screens do.
      await repo.getTasks(projectId: 'proj_1001');
      await connectivity.setOffline(true);
      await repo.updateStatus(projectId: 'proj_1001', taskId: 'task_2004', status: TaskStatus.done);

      // The list (which is offline-aware) shows it correctly.
      final listResult = await repo.getTasks(projectId: 'proj_1001');
      expect(listResult.data.firstWhere((t) => t.id == 'task_2004').status, TaskStatus.done);

      // Opening that same task's details (still offline, not yet synced)
      // must show the same thing — not the stale pre-edit value from the
      // live mock backend, which getTask() used to read unconditionally.
      final task = await repo.getTask('task_2004', projectId: 'proj_1001');
      expect(task.status, TaskStatus.done);
    },
  );
}
