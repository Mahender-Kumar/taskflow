import 'package:mocktail/mocktail.dart';
import 'package:taskflow/domain/entities/app_user.dart';
import 'package:taskflow/domain/entities/auth_session.dart';
import 'package:taskflow/domain/entities/org_role.dart';

class FakeAuthSession extends Fake implements AuthSession {}

bool _registered = false;

/// Registers mocktail fallback values for the app's custom types used with
/// `any()`/`captureAny()` matchers. Idempotent, so every test file that
/// needs it can call it from `setUpAll` (or indirectly via
/// [buildAuthenticatedSession]) without a "fallback already registered"
/// error when multiple test files share the same isolate.
void registerCommonFallbackValues() {
  if (_registered) return;
  _registered = true;
  registerFallbackValue(OrgRole.member);
  registerFallbackValue(FakeAuthSession());
  registerFallbackValue(const AppUser(id: 'fallback', name: 'Fallback', email: 'fallback@example.com'));
}
