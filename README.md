# TaskFlow

A Flutter client for TaskFlow — a lightweight project/task management app — built against a
bundled **mock JSON data set** instead of a live backend, per the assignment brief. The
networking/repository layer is written so it could be swapped for real HTTP calls later with
minimal changes elsewhere in the app.

## Contents

- [Architecture](#architecture)
- [Folder structure](#folder-structure)
- [State management](#state-management)
- [Mock data layer](#mock-data-layer)
- [Auth / token flow](#auth--token-flow)
- [Local setup](#local-setup)
- [Test credentials](#test-credentials)
- [Simulating errors and offline mode](#simulating-errors-and-offline-mode-for-reviewers)
- [Known limitations & trade-offs](#known-limitations--trade-offs)

## Architecture

Three layers, each only aware of the one below it:

```
presentation/   Widgets + Cubits. No data access, no direct JSON.
domain/         Entities, repository interfaces, use cases. Pure Dart — no Flutter import.
data/           Datasources, DTO models, repository implementations. The only layer that
                knows the mock JSON asset exists.
core/           Cross-cutting: DI, routing, theme, shared widgets, errors, simulated network.
```

`presentation` depends on `domain` (interfaces) and is wired to `data` (implementations) only
through `core/di/injector.dart`. If the mock backend were ever replaced with a real API, only
`data/` would need to change — every repository interface, entity, and Cubit stays the same.

See [ARCHITECTURE.md](ARCHITECTURE.md) for a diagram and the data-flow walkthrough.

## Folder structure

```
lib/
  core/
    constants/       asset paths, storage keys, the "force validation error" marker
    di/               get_it service locator (injector.dart)
    errors/           typed exceptions standing in for HTTP status codes
    network/          DebugSettingsStore (persisted dev toggles) + SimulatedNetwork (delay/error injection)
    routing/          go_router config, route path constants, auth-redirect
    theme/            AppTheme, AppSpacing
    utils/            client-side form validators
    widgets/           LoadingView, EmptyView, ErrorView, StaleDataBanner, badges, confirm dialog
  data/
    datasources/      MockDataSource (the JSON asset + in-memory CRUD), secure token storage,
                      offline cache, pending-ops queue, debug settings storage
    models/           DTOs with fromJson/toJson mirroring the asset's shape 1:1
    repositories_impl/  implements domain/repositories, applies SimulatedNetwork + offline/cache logic
  domain/
    entities/         plain Dart classes (Organization, AppUser, Project, TaskItem, AuthSession, ...)
    repositories/     abstract interfaces the data layer implements
    usecases/         AssignTaskUseCase, DeleteProjectUseCase, task filtering & status-summary functions
  presentation/
    app_shell/         bottom-navigation shell (StatefulShellRoute)
    features/
      splash/ auth/ dashboard/ projects/ tasks/ notifications/ profile/
        each holds its Cubit(s) + state, screen(s), and feature-local widgets
  app.dart            MaterialApp.router + AuthSessionCubit provider
  main.dart           bootstraps DI, runs the app
assets/mock_data/taskflow_mock_data.json   the provided mock data, bundled as a Flutter asset
test/                 unit, bloc, and widget tests (mirrors the lib/ structure)
integration_test/     end-to-end flow against the real mock data layer
```

## State management

**flutter_bloc (Cubit)**. Each feature owns a small Cubit + a sealed `State` hierarchy following
the `initial → loading → success/empty → error` shape the assignment describes, e.g.:

```dart
sealed class TaskListState extends Equatable {}
class TaskListInitial extends TaskListState {}
class TaskListLoading extends TaskListState {}
class TaskListSuccess extends TaskListState { final List<TaskItem> allTasks, visibleTasks; ... }
class TaskListEmpty extends TaskListState {}
class TaskListError extends TaskListState { final String message; }
```

Cubits never touch the mock JSON directly — they call a repository interface. Dependencies are
constructor-injected, resolved from `get_it` (`sl<...>()`) at the point a screen's `BlocProvider`
is created; there is no global mutable state or service-locator reach-through inside widgets.

**Why Cubit over full Bloc/events**: none of the app's interactions need to be modeled as a
stream of discrete events — every mutation maps directly to one user action → one repository
call → one new state, which is exactly what a Cubit's method-call API is for. Bloc's event layer
would add ceremony with no corresponding benefit here.

## Mock data layer

`MockDataSource` (`lib/data/datasources/mock_data_source.dart`) loads
`assets/mock_data/taskflow_mock_data.json` once via `rootBundle`, parses every top-level key into
its own typed model list, and holds a **mutable in-memory copy** — so creates/updates/deletes are
immediately visible everywhere, the way a real backend would hold state, without writing back to
the bundled asset itself. It has no knowledge of caching, offline mode, or network delay; it is a
plain data reader/writer, which is what keeps it swappable for a real HTTP client later.

Projects and tasks specifically also get a full-collection snapshot written to
`SharedPreferences` after every create/update/delete, and that snapshot — not the original
asset — is what's loaded on the next app start. In practice this means a project or task you
create survives fully closing and reopening the app; only the bundled JSON file on disk is ever
left untouched. New ids never collide with anything restored from a previous run because the
id counters fast-forward past the highest id found in the restored data.

Everything else lives in the repository implementations (`lib/data/repositories_impl/`):

- **Simulated delay & forced errors** — every repository call is wrapped in
  `SimulatedNetwork.run()`, which adds a randomized 300–800ms delay (or ~2.5s when "Force slow
  network" is on) and, if "Force network errors" is on, throws a simulated timeout instead of
  calling the datasource at all.
- **Offline cache** — after every successful online read, the fetched projects/tasks list is
  mirrored to `SharedPreferences` (`CacheLocalDataSource`). When the device is in simulated
  offline mode, reads are served from that cache instead, wrapped in a `Cached<T>` with
  `isStale: true` so the UI can show a "showing cached data" banner.
- **Offline pending-ops queue** — task edits made while offline (status/priority/assignee, or a
  full edit via the Edit screen) are applied optimistically to the cached copy and appended to a
  queue (`PendingOpsLocalDataSource`). Going back online does **not** auto-sync — tapping "Sync
  now" in Profile is what replays the queue through the real datasource calls and clears it, so
  the queue is actually visible/demonstrable rather than clearing itself instantly.
- **Deterministic error triggers**, independent of the toggles above — see
  [Simulating errors](#simulating-errors-and-offline-mode-for-reviewers).

Request/response-style models exist as the DTOs in `data/models/` (hand-written
`fromJson`/`toJson`, no code generation) — deliberately kept separate from the `domain/entities/`
classes the rest of the app works with, so a JSON shape change never leaks past the data layer.

## Auth / token flow

Modeled as JWT-style but entirely simulated — no real network call:

1. **Login** — `AuthRepository.login()` matches email/password against `auth_mock.test_credentials`
   in the bundled JSON, resolves the matching user + org/role, and builds an access/refresh token
   pair using `auth_mock.mock_login_response` (`access_token_expires_in_seconds` = 900 = 15 min).
   Only the tokens are written to storage — **the password is never persisted**, and no token
   value is ever logged.
2. **Storage** — the token pair, expiry timestamps, user id, org id, and role are kept in
   `flutter_secure_storage` (`SecureTokenLocalDataSource`), not `SharedPreferences`.
3. **Session check (Splash)** — on launch, `AuthSessionCubit.checkExistingSession()` reads any
   stored session. If the access token has expired but the refresh token hasn't, it's silently
   refreshed; if the refresh token has also expired, storage is cleared and the user lands on
   Login.
4. **Refresh-before-use** — every authenticated Cubit action calls
   `AuthSessionCubit.ensureValidSession()` first, which mints a new access token (new expiry, same
   refresh token) if the current one has expired — the mock equivalent of an HTTP interceptor
   attaching a fresh `Authorization` header.
5. **Logout** — clears secure storage and flips `AuthSessionCubit` to `Unauthenticated`; the
   router's `redirect` callback (driven by that same Cubit) immediately blocks every protected
   route.
6. **Register** — simulates success into local, in-memory session state only, per the
   assignment; it is intentionally *not* written to secure storage, so (unlike a real login) it
   does not survive an app restart. See [Known limitations](#known-limitations--trade-offs).

**Authorization** (Task 03): a user's role (`org_admin` / `member`) is resolved at login. Project
deletion is gated on `org_admin` in two independent places — the UI hides the option, and
`DeleteProjectUseCase` / `ProjectRepositoryImpl.deleteProject()` both re-check the role before
acting — so a non-admin cannot bypass the restriction via a direct action or deep link, the same
way a real backend would enforce it. Task assignment similarly validates the target user belongs
to the task's organization in `AssignTaskUseCase`, not just by filtering the picker list.

## Local setup

- Flutter 3.44.8 (stable channel) / Dart 3.12.2 — check with `flutter --version`
- Android SDK with an emulator or device for the Android target (iOS optional, per the brief)

```bash
flutter pub get                          # install dependencies
flutter run                              # run on a connected device/emulator (defaults to it)
flutter test                             # unit + bloc + widget tests
flutter test integration_test/app_test.dart -d <device-id>   # end-to-end flow (needs a device/emulator; not supported on web)
flutter build apk --release              # release APK -> build/app/outputs/flutter-apk/app-release.apk
```

No environment variables or secrets are required — everything runs against the bundled asset.

## Test credentials

All passwords are `Password123!`. Straight from `auth_mock.test_credentials` in
`assets/mock_data/taskflow_mock_data.json`.

| Organization | Role | Email |
|---|---|---|
| Nimbus Digital (Org A) | org_admin | `ava.admin@nimbusdigital.test` |
| Nimbus Digital (Org A) | member | `marcus.member@nimbusdigital.test` |
| Harborlight Studios (Org B) | org_admin | `daniel.admin@harborlightstudios.test` |
| Harborlight Studios (Org B) | member | `elena.member@harborlightstudios.test` |

The Login screen's "Test credentials" expander taps any of these into the form for convenience.

## Simulating errors and offline mode (for reviewers)

All of the following live in **Profile → Developer options**:

| Toggle | Effect |
|---|---|
| **Force network errors** | Every data call fails with a simulated timeout, after the usual delay. |
| **Force slow network** | Stretches the simulated delay to ~2.5s (loading states become easy to see/screenshot). |
| **Simulate offline mode** | Projects/tasks are served from the last-cached copy (banner shown, marked stale). Task edits (status/priority/assignee, or a full edit) are queued instead of failing. Toggling back off does *not* auto-sync — tap "Sync now" in Profile to replay the queue. |

Each toggle takes effect immediately for anything fetched *after* you flip it (a snackbar
confirms this). It does **not** retroactively refresh a screen that's already loaded — the
Dashboard/Projects/Notifications tabs each load once and then keep their state as you switch
between tabs, exactly like a real app's tab bar. Pull-to-refresh (or navigate into a project,
which always fetches fresh) to see a toggle's effect on a screen you'd already visited.

Deterministic triggers that work **regardless of the toggles above**:

- Opening/creating/editing anything with an id that doesn't exist in the mock dataset returns a
  simulated **404** (`NotFoundException`) — e.g. this happens naturally if a task is deleted in
  one tab of the UI and still referenced elsewhere.
- Creating or editing a **project or task** with the title/name set to exactly
  `FORCE_VALIDATION_ERROR` returns a simulated **validation error** (`ValidationException`).
- Assigning a task to a user id that isn't a member of the task's organization returns a
  simulated **validation error**, enforced in `AssignTaskUseCase` (not just the picker's filtered
  list).

## Known limitations & trade-offs

- **Manual JSON models over code generation** — `fromJson`/`toJson` are hand-written rather than
  generated (`freezed`/`json_serializable`), trading a little boilerplate for zero `build_runner`
  dependency and easier review.
- **Offline detection is a manual toggle**, not real connectivity monitoring — per the
  assignment's own suggestion, since there's no real backend to actually go offline from.
- **Offline pending-ops queue covers task status/priority/assignee only**, not full task
  create/edit/delete or any project mutation — those require being online. This keeps the queue's
  conflict-resolution surface small and predictable for a mock/demo app.
- **Registered accounts don't survive an app restart** (see [Auth flow](#auth--token-flow)) since
  they're never persisted anywhere but in-memory session state, matching the assignment's
  "simulate success... local state" wording for registration.
- **Comments** (`comments` in the mock dataset) are parsed into a model/entity as required, but no
  UI is built for them — no comment-related screen appears in the assignment's required or bonus
  scope.
- **No production analytics/crash reporting** — out of scope for a mock-data assignment; the only
  logging is Flutter's own debug console, and no token values are ever printed to it.
