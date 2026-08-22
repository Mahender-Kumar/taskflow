import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/core/network/debug_settings_store.dart';
import 'package:taskflow/domain/repositories/connectivity_repository.dart';
import 'package:taskflow/domain/repositories/task_repository.dart';
import 'package:taskflow/presentation/features/profile/cubit/profile_cubit.dart';

class _MockConnectivityRepository extends Mock implements ConnectivityRepository {}

class _MockTaskRepository extends Mock implements TaskRepository {}

void main() {
  late DebugSettingsStore debugSettings;
  late _MockConnectivityRepository connectivity;
  late _MockTaskRepository taskRepository;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    debugSettings = DebugSettingsStore(await SharedPreferences.getInstance())..load();
    connectivity = _MockConnectivityRepository();
    taskRepository = _MockTaskRepository();
    when(() => connectivity.isOffline).thenReturn(false);
    when(() => taskRepository.pendingOpsCount).thenReturn(0);
  });

  blocTest<ProfileCubit, ProfileState>(
    'going back online does NOT auto-sync — the queue is only replayed by an explicit sync() call',
    setUp: () => when(() => connectivity.setOffline(false)).thenAnswer((_) async {}),
    build: () => ProfileCubit(debugSettings, connectivity, taskRepository),
    seed: () => ProfileState(
      forceErrors: false,
      forceSlow: false,
      offline: true,
      pendingOpsCount: 2,
      syncing: false,
    ),
    act: (cubit) => cubit.setOffline(false),
    expect: () => [
      predicate<ProfileState>((s) => !s.offline && s.pendingOpsCount == 2 && !s.syncing),
    ],
    verify: (_) => verifyNever(() => taskRepository.syncPendingOps()),
  );

  blocTest<ProfileCubit, ProfileState>(
    'sync() replays the queue and clears the pending count',
    setUp: () => when(() => taskRepository.syncPendingOps()).thenAnswer((_) async {
      when(() => taskRepository.pendingOpsCount).thenReturn(0);
      return 2;
    }),
    build: () => ProfileCubit(debugSettings, connectivity, taskRepository),
    seed: () => ProfileState(forceErrors: false, forceSlow: false, offline: false, pendingOpsCount: 2, syncing: false),
    act: (cubit) => cubit.sync(),
    expect: () => [
      predicate<ProfileState>((s) => s.syncing),
      predicate<ProfileState>((s) => !s.syncing && s.pendingOpsCount == 0),
    ],
  );
}
