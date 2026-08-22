import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/core/network/debug_settings_store.dart';
import 'package:taskflow/core/network/simulated_network.dart';
import 'package:taskflow/data/datasources/cache_local_datasource.dart';
import 'package:taskflow/data/datasources/mock_data_source.dart';
import 'package:taskflow/data/datasources/pending_ops_local_datasource.dart';
import 'package:taskflow/data/repositories_impl/connectivity_repository_impl.dart';
import 'package:taskflow/data/repositories_impl/org_member_repository_impl.dart';
import 'package:taskflow/data/repositories_impl/task_repository_impl.dart';
import 'package:taskflow/domain/entities/task_priority.dart';
import 'package:taskflow/domain/entities/task_status.dart';
import 'package:taskflow/domain/repositories/task_repository.dart';
import 'package:taskflow/domain/usecases/assign_task_usecase.dart';
import 'package:taskflow/presentation/features/tasks/cubit/task_details_cubit.dart';
import 'package:taskflow/presentation/features/tasks/cubit/task_list_cubit.dart';

import '../../helpers/fake_auth_session.dart';

/// Builds the real (non-mocked) TaskRepository, exactly as `injector.dart`
/// wires it — so this test exercises the actual singleton-sharing behavior
/// between Project Details' TaskListCubit and Task Details' TaskDetailsCubit
/// in the real app, not a stubbed approximation of it.
TaskRepository _buildRealTaskRepository(SharedPreferences prefs) {
  final debugSettings = DebugSettingsStore(prefs)..load();
  final dataSource = MockDataSource(prefs);
  final cache = CacheLocalDataSource(prefs);
  final pendingOps = PendingOpsLocalDataSource(prefs);
  final connectivity = ConnectivityRepositoryImpl(debugSettings);
  final network = SimulatedNetwork(debugSettings);
  return TaskRepositoryImpl(dataSource, cache, pendingOps, connectivity, network);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test(
    'a status/priority change made on Task Details is reflected by Project Details\' '
    'task list after refresh — both screens share one TaskRepository singleton',
    () async {
      final prefs = await SharedPreferences.getInstance();
      final taskRepository = _buildRealTaskRepository(prefs);
      final auth = buildAuthenticatedSession();
      final assignTaskUseCase = AssignTaskUseCase(
        taskRepository,
        OrgMemberRepositoryImpl(MockDataSource(prefs), SimulatedNetwork(DebugSettingsStore(prefs)..load())),
      );

      // Project Details' cubit, as it would be on that screen.
      final taskListCubit = TaskListCubit(taskRepository, assignTaskUseCase, auth.cubit, 'proj_1001');
      await taskListCubit.load();

      // Task Details' cubit for one specific task, as it would be on that screen.
      final taskDetailsCubit =
          TaskDetailsCubit(taskRepository, assignTaskUseCase, auth.cubit, 'proj_1001', 'task_2004');
      await taskDetailsCubit.load();

      await taskDetailsCubit.updateStatus(TaskStatus.done);
      await taskDetailsCubit.updatePriority(TaskPriority.high);

      await taskListCubit.refresh();

      final state = taskListCubit.state;
      expect(state, isA<TaskListSuccess>());
      final task = (state as TaskListSuccess).allTasks.firstWhere((t) => t.id == 'task_2004');

      expect(task.status, TaskStatus.done);
      expect(task.priority, TaskPriority.high);

      await taskListCubit.close();
      await taskDetailsCubit.close();
    },
  );
}
