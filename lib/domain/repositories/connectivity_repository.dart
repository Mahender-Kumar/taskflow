/// Stands in for real connectivity detection (Task 08). Backed by a
/// developer-facing toggle instead of a real network check, per the
/// assignment's own suggestion — see README "Simulating offline mode".
abstract class ConnectivityRepository {
  bool get isOffline;

  Future<void> setOffline(bool offline);
}
