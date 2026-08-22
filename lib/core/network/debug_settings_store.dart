import 'package:shared_preferences/shared_preferences.dart';

/// Cross-cutting "feature flag" style store for the simulated network
/// conditions the assignment asks for (Task 07 / Task 08): forcing errors,
/// forcing a slow connection, and simulating offline mode.
///
/// Values are cached in memory for synchronous reads (consulted on every
/// mock data call) and mirrored to [SharedPreferences] so the toggles survive
/// an app restart, which makes them easy for a reviewer to demonstrate.
class DebugSettingsStore {
  DebugSettingsStore(this._prefs);

  final SharedPreferences _prefs;

  static const _kForceErrors = 'debug.force_errors';
  static const _kForceSlow = 'debug.force_slow';
  static const _kOffline = 'debug.offline_mode';

  bool _forceErrors = false;
  bool _forceSlow = false;
  bool _offline = false;

  bool get forceErrors => _forceErrors;
  bool get forceSlow => _forceSlow;
  bool get offline => _offline;

  /// Must be called once at startup (see `injector.dart`) before anything
  /// reads these flags.
  void load() {
    _forceErrors = _prefs.getBool(_kForceErrors) ?? false;
    _forceSlow = _prefs.getBool(_kForceSlow) ?? false;
    _offline = _prefs.getBool(_kOffline) ?? false;
  }

  Future<void> setForceErrors(bool value) async {
    _forceErrors = value;
    await _prefs.setBool(_kForceErrors, value);
  }

  Future<void> setForceSlow(bool value) async {
    _forceSlow = value;
    await _prefs.setBool(_kForceSlow, value);
  }

  Future<void> setOffline(bool value) async {
    _offline = value;
    await _prefs.setBool(_kOffline, value);
  }
}
