import 'dart:math';

import '../errors/exceptions.dart';
import 'debug_settings_store.dart';

/// Wraps every mock-datasource call so it behaves a little more like a real
/// network request: a randomized 300-800ms delay (Task 07 bonus), stretched
/// to ~2.5s when "force slow network" is toggled on, and a simulated total
/// outage (a [TimeoutException]) when "force network errors" is toggled on.
///
/// Deterministic error triggers (an unknown id -> 404, a specific "magic"
/// title -> validation error) are intentionally NOT handled here — they live
/// next to the business logic that knows what a valid id/title looks like,
/// so they still fire even when both toggles are off. See the datasource and
/// README for exactly how those are triggered.
class SimulatedNetwork {
  SimulatedNetwork(this._settings, [Random? random]) : _random = random ?? Random();

  final DebugSettingsStore _settings;
  final Random _random;

  Future<T> run<T>(Future<T> Function() action) async {
    final delayMs = _settings.forceSlow ? 2500 : 300 + _random.nextInt(501);
    await Future<void>.delayed(Duration(milliseconds: delayMs));

    if (_settings.forceErrors) {
      throw const TimeoutException(
        'Simulated network timeout (Force network errors is ON in Profile > Developer options).',
      );
    }

    return action();
  }
}
