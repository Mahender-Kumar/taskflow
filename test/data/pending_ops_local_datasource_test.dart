import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/data/datasources/pending_ops_local_datasource.dart';
import 'package:taskflow/data/models/pending_op_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('adding the very first op to an empty queue does not throw', () async {
    final prefs = await SharedPreferences.getInstance();
    final source = PendingOpsLocalDataSource(prefs);

    // Regression: readAll() used to return `const []` when nothing had ever
    // been persisted, and add() mutated that list in place — throwing
    // "Cannot add to an unmodifiable list" on every user's very first
    // offline edit of a session.
    await source.add(PendingOpModel(
      id: 'op_1',
      type: 'update_status',
      taskId: 'task_1',
      payload: const {'status': 'done'},
      queuedAt: DateTime(2026, 1, 1),
    ));

    expect(source.readAll(), hasLength(1));
  });
}
