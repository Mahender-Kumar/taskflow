import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:taskflow/data/datasources/mock_data_source.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('a created project survives being reloaded by a fresh MockDataSource (simulated app restart)', () async {
    final prefs = await SharedPreferences.getInstance();

    final firstRun = MockDataSource(prefs);
    await firstRun.ensureLoaded();
    final created = firstRun.createProject(orgId: 'org_a1b2c3', name: 'Persisted Project', description: 'test');
    // Persistence is fire-and-forget; let its Future settle before "restarting".
    await Future<void>.delayed(Duration.zero);

    final secondRun = MockDataSource(prefs);
    await secondRun.ensureLoaded();

    final reloaded = secondRun.getProjects('org_a1b2c3');
    expect(reloaded.any((p) => p.id == created.id && p.name == 'Persisted Project'), isTrue);
  });

  test('a deleted task stays deleted after a simulated restart', () async {
    final prefs = await SharedPreferences.getInstance();

    final firstRun = MockDataSource(prefs);
    await firstRun.ensureLoaded();
    firstRun.deleteTask('task_2001');
    await Future<void>.delayed(Duration.zero);

    final secondRun = MockDataSource(prefs);
    await secondRun.ensureLoaded();

    expect(secondRun.getTasks('proj_1001').any((t) => t.id == 'task_2001'), isFalse);
  });

  test('id counters continue past whatever was persisted, avoiding collisions across restarts', () async {
    final prefs = await SharedPreferences.getInstance();

    final firstRun = MockDataSource(prefs);
    await firstRun.ensureLoaded();
    final first = firstRun.createProject(orgId: 'org_a1b2c3', name: 'One', description: '');
    await Future<void>.delayed(Duration.zero);

    final secondRun = MockDataSource(prefs);
    await secondRun.ensureLoaded();
    final second = secondRun.createProject(orgId: 'org_a1b2c3', name: 'Two', description: '');

    expect(second.id, isNot(equals(first.id)));
  });
}
