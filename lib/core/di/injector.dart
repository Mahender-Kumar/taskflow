import 'package:get_it/get_it.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../data/datasources/cache_local_datasource.dart';
import '../../data/datasources/mock_data_source.dart';
import '../../data/datasources/pending_ops_local_datasource.dart';
import '../../data/datasources/secure_token_local_datasource.dart';
import '../../data/repositories_impl/auth_repository_impl.dart';
import '../../data/repositories_impl/connectivity_repository_impl.dart';
import '../../data/repositories_impl/notification_repository_impl.dart';
import '../../data/repositories_impl/org_member_repository_impl.dart';
import '../../data/repositories_impl/project_repository_impl.dart';
import '../../data/repositories_impl/task_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/connectivity_repository.dart';
import '../../domain/repositories/notification_repository.dart';
import '../../domain/repositories/org_member_repository.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/repositories/task_repository.dart';
import '../../domain/usecases/assign_task_usecase.dart';
import '../../domain/usecases/delete_project_usecase.dart';
import '../../presentation/features/auth/cubit/auth_session_cubit.dart';
import '../network/debug_settings_store.dart';
import '../network/simulated_network.dart';

/// Service locator used for dependency injection (Task 01). Cubits that
/// only need a single, screen-scoped instance are constructed directly by
/// their screen's `BlocProvider` (reading their dependencies from [sl]);
/// only genuinely app-wide singletons — the mock data source, the
/// repositories, and the session cubit that drives routing — live here.
final sl = GetIt.instance;

Future<void> setupInjector() async {
  final prefs = await SharedPreferences.getInstance();
  sl.registerSingleton<SharedPreferences>(prefs);

  final debugSettings = DebugSettingsStore(prefs)..load();
  sl.registerSingleton<DebugSettingsStore>(debugSettings);

  sl.registerLazySingleton<SimulatedNetwork>(() => SimulatedNetwork(sl()));
  sl.registerLazySingleton<MockDataSource>(() => MockDataSource(sl()));
  sl.registerLazySingleton<SecureTokenLocalDataSource>(() => SecureTokenLocalDataSource());
  sl.registerLazySingleton<CacheLocalDataSource>(() => CacheLocalDataSource(sl()));
  sl.registerLazySingleton<PendingOpsLocalDataSource>(() => PendingOpsLocalDataSource(sl()));

  sl.registerLazySingleton<ConnectivityRepository>(() => ConnectivityRepositoryImpl(sl()));
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl(), sl(), sl()));
  sl.registerLazySingleton<ProjectRepository>(() => ProjectRepositoryImpl(sl(), sl(), sl(), sl()));
  sl.registerLazySingleton<TaskRepository>(() => TaskRepositoryImpl(sl(), sl(), sl(), sl(), sl()));
  sl.registerLazySingleton<OrgMemberRepository>(() => OrgMemberRepositoryImpl(sl(), sl()));
  sl.registerLazySingleton<NotificationRepository>(() => NotificationRepositoryImpl(sl(), sl()));

  sl.registerFactory<AssignTaskUseCase>(() => AssignTaskUseCase(sl(), sl()));
  sl.registerFactory<DeleteProjectUseCase>(() => DeleteProjectUseCase(sl()));

  sl.registerLazySingleton<AuthSessionCubit>(() => AuthSessionCubit(sl()));
}

/// Test hook: drops every registration so a fresh `setupInjector()` (or a
/// hand-rolled set of fakes) can be installed between tests.
Future<void> resetInjector() => sl.reset();
