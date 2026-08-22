import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';

class CachedJson {
  const CachedJson({required this.items, required this.cachedAt});

  final List<dynamic> items;
  final DateTime cachedAt;
}

/// Persists the last successfully loaded projects/tasks lists so they can
/// still be shown (marked stale) while the app is in simulated offline mode
/// (Task 08).
class CacheLocalDataSource {
  CacheLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  Future<void> saveProjects(String orgId, List<Map<String, dynamic>> items) async {
    final key = '${AppConstants.cachedProjectsKey}.$orgId';
    await _prefs.setString(key, jsonEncode(items));
    await _prefs.setString('$key${AppConstants.cachedAtSuffix}', DateTime.now().toIso8601String());
  }

  CachedJson? readProjects(String orgId) => _read('${AppConstants.cachedProjectsKey}.$orgId');

  Future<void> saveTasks(String projectId, List<Map<String, dynamic>> items) async {
    final key = '${AppConstants.cachedTasksKeyPrefix}$projectId';
    await _prefs.setString(key, jsonEncode(items));
    await _prefs.setString('$key${AppConstants.cachedAtSuffix}', DateTime.now().toIso8601String());
  }

  CachedJson? readTasks(String projectId) => _read('${AppConstants.cachedTasksKeyPrefix}$projectId');

  CachedJson? _read(String key) {
    final raw = _prefs.getString(key);
    if (raw == null) return null;
    final cachedAtRaw = _prefs.getString('$key${AppConstants.cachedAtSuffix}');
    return CachedJson(
      items: jsonDecode(raw) as List<dynamic>,
      cachedAt: cachedAtRaw != null ? DateTime.parse(cachedAtRaw) : DateTime.now(),
    );
  }
}
