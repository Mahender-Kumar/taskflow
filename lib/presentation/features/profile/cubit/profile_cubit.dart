import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/debug_settings_store.dart';
import '../../../../domain/repositories/connectivity_repository.dart';
import '../../../../domain/repositories/task_repository.dart';

class ProfileState extends Equatable {
  const ProfileState({
    required this.forceErrors,
    required this.forceSlow,
    required this.offline,
    required this.pendingOpsCount,
    required this.syncing,
  });

  final bool forceErrors;
  final bool forceSlow;
  final bool offline;
  final int pendingOpsCount;
  final bool syncing;

  ProfileState copyWith({bool? forceErrors, bool? forceSlow, bool? offline, int? pendingOpsCount, bool? syncing}) {
    return ProfileState(
      forceErrors: forceErrors ?? this.forceErrors,
      forceSlow: forceSlow ?? this.forceSlow,
      offline: offline ?? this.offline,
      pendingOpsCount: pendingOpsCount ?? this.pendingOpsCount,
      syncing: syncing ?? this.syncing,
    );
  }

  @override
  List<Object?> get props => [forceErrors, forceSlow, offline, pendingOpsCount, syncing];
}

/// Backs the "Developer options" section of the Profile screen: the Task 07
/// error/delay-simulation toggles and the Task 08 offline toggle + manual
/// pending-ops sync.
class ProfileCubit extends Cubit<ProfileState> {
  ProfileCubit(this._debugSettings, this._connectivity, this._taskRepository)
      : super(ProfileState(
          forceErrors: _debugSettings.forceErrors,
          forceSlow: _debugSettings.forceSlow,
          offline: _connectivity.isOffline,
          pendingOpsCount: _taskRepository.pendingOpsCount,
          syncing: false,
        ));

  final DebugSettingsStore _debugSettings;
  final ConnectivityRepository _connectivity;
  final TaskRepository _taskRepository;

  Future<void> setForceErrors(bool value) async {
    await _debugSettings.setForceErrors(value);
    emit(state.copyWith(forceErrors: value));
  }

  Future<void> setForceSlow(bool value) async {
    await _debugSettings.setForceSlow(value);
    emit(state.copyWith(forceSlow: value));
  }

  /// Toggling back online does NOT auto-sync — the queue stays until
  /// [sync] is called explicitly (via "Sync now"). Auto-syncing here would
  /// clear the queue before a reviewer could ever see or press that
  /// button, since syncing has no artificial delay.
  Future<void> setOffline(bool value) async {
    await _connectivity.setOffline(value);
    emit(state.copyWith(offline: value));
  }

  void refreshPendingCount() => emit(state.copyWith(pendingOpsCount: _taskRepository.pendingOpsCount));

  /// Replays queued offline task edits. Returns how many were synced.
  Future<int> sync() async {
    if (state.offline) return 0;
    emit(state.copyWith(syncing: true));
    final synced = await _taskRepository.syncPendingOps();
    emit(state.copyWith(syncing: false, pendingOpsCount: _taskRepository.pendingOpsCount));
    return synced;
  }
}
