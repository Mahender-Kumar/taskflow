# TaskFlow — Architecture Document

## Layers and data flow

```
┌─────────────────────────────────────────────────────────────────────┐
│ presentation/                                                       │
│   Screens (StatelessWidget) ── BlocProvider ──> Cubit                │
│   Cubit calls a domain repository INTERFACE, never a datasource      │
│   Cubit emits a sealed State; the screen's BlocBuilder renders it    │
└───────────────────────────────┬───────────────────────────────────────┘
                                 │ depends on (interfaces only)
┌───────────────────────────────▼───────────────────────────────────────┐
│ domain/                                                              │
│   entities/        plain Dart, no JSON/Flutter knowledge              │
│   repositories/     abstract interfaces (AuthRepository, ...)          │
│   usecases/        AssignTaskUseCase, DeleteProjectUseCase,            │
│                     filterTasks(), summarizeTasksByStatus()            │
└───────────────────────────────┬───────────────────────────────────────┘
                                 │ implemented by
┌───────────────────────────────▼───────────────────────────────────────┐
│ data/                                                                │
│   repositories_impl/  domain interface -> concrete implementation      │
│       ├─ applies SimulatedNetwork (delay + forced-error injection)     │
│       ├─ checks ConnectivityRepository -> serves CacheLocalDataSource   │
│       │    when "offline", or queues via PendingOpsLocalDataSource      │
│       └─ maps datasource results (models) to domain entities           │
│   datasources/                                                        │
│       MockDataSource         in-memory CRUD over the parsed JSON asset │
│       SecureTokenLocalDataSource   flutter_secure_storage (tokens)      │
│       CacheLocalDataSource         SharedPreferences (offline cache)    │
│       PendingOpsLocalDataSource    SharedPreferences (offline queue)    │
│       DebugSettingsStore           SharedPreferences (dev toggles)      │
│   models/            DTOs: fromJson/toJson, 1:1 with the JSON shape     │
└─────────────────────────────────────────────────────────────────────┘
```

A screen never imports anything from `data/`. `core/di/injector.dart` is the only file that
wires a domain interface to its data-layer implementation, via `get_it`. Swapping the mock
backend for a real API means rewriting `data/datasources/mock_data_source.dart` (and the
`repositories_impl/` classes that call it) to make real HTTP requests instead — nothing in
`domain/` or `presentation/` would need to change, because they only ever depended on the
interfaces.

## State management

Every feature Cubit follows the same shape:

```
FooState (sealed)
├── FooInitial      (only where the screen doesn't auto-load on construction)
├── FooLoading
├── FooSuccess(data, ...)
├── FooEmpty         (only for list screens where "zero results" needs distinct messaging)
└── FooError(message)
```

Mutations (create/update/delete/status change/assignment) are Cubit methods that call the
repository directly and let exceptions propagate to the calling widget, which shows them as a
snackbar — this keeps a failed mutation from discarding an already-successfully-loaded list
(unlike a failed *read*, which legitimately does transition the Cubit to its `Error` state).

`AuthSessionCubit` is the one cross-cutting Cubit: it's a `get_it` singleton, provided once at
the app root, and is what `go_router`'s `redirect` callback reads to decide whether a route is
reachable.

## Simulated authentication

```
Login screen
   └─> LoginCubit.submit(email, password)
         └─> AuthRepository.login(...)
               ├─ looks up auth_mock.test_credentials for a match
               ├─ looks up the matching user + org_members role
               ├─ builds AuthSession { tokens, accessExpiresAt = now + 900s, refreshExpiresAt = now + 7d }
               └─ SecureTokenLocalDataSource.save(...)   (never the password)
         └─> AuthSessionCubit.setSession(session)   -- flips app-wide state to Authenticated
         └─> go_router redirect fires (refreshListenable) -> navigates to /home
```

Every authenticated Cubit action starts with `AuthSessionCubit.ensureValidSession()`:

```
if access token not expired -> return session unchanged
else if refresh token expired -> clear storage, emit Unauthenticated, throw UnauthorizedException
else -> mint a new access token + expiry, persist it, emit the updated Authenticated state
```

This is the mock stand-in for an HTTP client's request interceptor — it runs before the "real"
call, the same place a header would be attached in a live implementation.

## Local storage

| What | Where | Why |
|---|---|---|
| Access/refresh token pair, expiry, role | `flutter_secure_storage` | Tokens are secrets; never `SharedPreferences`. |
| Cached projects/tasks (for offline mode) | `SharedPreferences` (JSON-encoded) | Not sensitive; needs to persist across restarts cheaply. |
| Pending offline-edit queue | `SharedPreferences` (JSON-encoded) | Same reasoning; small, structured, append/remove. |
| Developer toggles (force error/slow/offline) | `SharedPreferences` | Deliberately persisted so a reviewer's toggle survives a hot restart while testing. |

## Error handling

`core/errors/exceptions.dart` defines a small sealed hierarchy standing in for HTTP status codes:
`NotFoundException` (404), `ValidationException` (422), `TimeoutException` (network), and
`ForbiddenException`/`UnauthorizedException` (403/401). Repository implementations throw these;
Cubits catch `AppException` specifically (falling back to a generic message for anything
unexpected) and turn it into an `Error` state or propagate it to the caller for mutations. Every
list/detail screen has a distinct loading/empty/error visual via the shared `LoadingView`,
`EmptyView`, and `ErrorView` widgets.

## Navigation

`go_router`, with a `StatefulShellRoute.indexedStack` for the four bottom-nav tabs
(Dashboard/Projects/Notifications/Profile) so each tab preserves its own stack and scroll
position. Project Details, Task Details, and Create/Edit Task are top-level routes outside the
shell (full-screen with a back arrow). The `redirect` callback is re-evaluated automatically
whenever `AuthSessionCubit` emits, via a small `Stream`-to-`Listenable` bridge
(`GoRouterRefreshStream`) — so a logout or an expired refresh token blocks protected routes
immediately, without any screen having to manually trigger a redirect.

## Key decisions & trade-offs

- **Cubit over full Bloc** — every interaction here is "one user action → one repository call →
  one new state"; Bloc's event layer buys nothing extra for that shape.
- **get_it over a Provider/Riverpod-style tree for cross-cutting singletons** — repositories and
  the mock datasource are genuinely global singletons for the app's lifetime; `get_it` expresses
  that directly instead of needing an ancestor widget just to hold them. Screen-scoped Cubits are
  still created via `BlocProvider`, so widget-tree-scoped disposal still works normally.
- **Manual JSON models, no code generation** — avoids a `build_runner` step entirely; for a
  dataset this size the boilerplate cost is small and the models never need to evolve except in
  lockstep with the fixed `mock-data.json` shape.
- **Offline = a toggle, not `connectivity_plus`** — matches what the assignment brief itself
  suggests, and keeps offline behavior fully deterministic for grading rather than depending on
  the reviewer's actual network state.
- **Combined "Project Details" + "Task List"** — the JSON models tasks strictly as children of a
  project, so the task list is always project-scoped; showing the status summary and the
  filterable task list on the same screen avoids an artificial extra screen and matches how the
  mock data is actually shaped.
