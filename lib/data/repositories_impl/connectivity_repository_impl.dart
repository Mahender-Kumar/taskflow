import '../../core/network/debug_settings_store.dart';
import '../../domain/repositories/connectivity_repository.dart';

class ConnectivityRepositoryImpl implements ConnectivityRepository {
  ConnectivityRepositoryImpl(this._settings);

  final DebugSettingsStore _settings;

  @override
  bool get isOffline => _settings.offline;

  @override
  Future<void> setOffline(bool offline) => _settings.setOffline(offline);
}
