import 'dart:async';

import 'package:flutter/foundation.dart';

/// Bridges a `Stream` (here, a Cubit's state stream) to `Listenable` so
/// `GoRouter`'s `refreshListenable` re-evaluates `redirect` every time
/// `AuthSessionCubit` emits a new state.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners();
    _subscription = stream.asBroadcastStream().listen((_) => notifyListeners());
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
