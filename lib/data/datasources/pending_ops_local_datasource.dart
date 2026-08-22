import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../models/pending_op_model.dart';

/// Persists the offline pending-operations queue (Task 08 bonus) so queued
/// task edits survive an app restart and can be replayed once the device
/// goes back "online".
class PendingOpsLocalDataSource {
  PendingOpsLocalDataSource(this._prefs);

  final SharedPreferences _prefs;

  List<PendingOpModel> readAll() {
    final raw = _prefs.getString(AppConstants.pendingOpsKey);
    // A growable `[]`, not `const []` — callers (namely `add`) mutate the
    // list returned here, which throws on a const/unmodifiable list.
    if (raw == null) return [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => PendingOpModel.fromJson(e as Map<String, dynamic>)).toList();
  }

  Future<void> _writeAll(List<PendingOpModel> ops) async {
    await _prefs.setString(AppConstants.pendingOpsKey, jsonEncode(ops.map((o) => o.toJson()).toList()));
  }

  Future<void> add(PendingOpModel op) async {
    final ops = readAll();
    ops.add(op);
    await _writeAll(ops);
  }

  Future<void> removeById(String id) async {
    final ops = readAll()..removeWhere((o) => o.id == id);
    await _writeAll(ops);
  }

  Future<void> clear() async {
    await _prefs.remove(AppConstants.pendingOpsKey);
  }
}
