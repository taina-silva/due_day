# Navigation

GoRouter, defined in `lib/core/navigation/app_router.dart` (`createAppRouter(authBloc)`). Recipe: [add-route](../skills/add-route/SKILL.md).

## Auth guard

`refreshListenable: GoRouterRefreshStream(authBloc.stream)` re-runs `redirect` on every auth change:

- Auth still resolving → stay on `/` (splash).
- Unauthenticated → protected routes redirect to `/login`.
- Authenticated → `/`, `/login`, `/signup` redirect to `/dashboard`.

## Structure

- **Root routes** (full screen, no bottom nav): `/`, `/login`, `/signup`, `/profile`, `/notifications`, `/transactions/import`.
- **Tabs** (`StatefulShellRoute.indexedStack`, each with its own navigator key, so state is kept per tab): `/dashboard`, `/transactions` (+ `history`, `schedule`), `/accounts`, `/categories`.

A page that needs its own bottom action bar must be a root route — shell routes sit under the floating bottom nav.

## Opening the import from outside the app

Two things open `/transactions/import` without the user navigating there: a statement opened or shared with DueDay (Android `ACTION_VIEW` / `ACTION_SEND`, IMP-017) and a tap on the weekly reminder (SCH-001).

- Android: `MainActivity` reads the file through `contentResolver` and answers the `dueday/incoming_file` channel (`getInitialFile` on cold start, `onNewFile` from `onNewIntent`). `IncomingFileService` decodes it with `decodeStatementBytes` (same UTF-8/Latin-1 rule as the picker).
- `PendingImportCoordinator` (`lib/core/navigation/`) holds the request. `MainWrapperPage` pushes `/transactions/import` (the file travels in `extra` as a `PickedStatementFile`) only when the shell is mounted (signed in) and the biometric lock is open; it retries after unlock and on resume. Nothing is dropped while the app is locked or the user is signed out.
- `StatementImportPage(initialFile:)` starts at parsing, so the account picker opens straight away.

## Usage

```dart
context.go('/dashboard');            // switch tab / reset stack
context.push('/profile');            // push on top
context.pop();
context.go('/categories', extra: true); // pass params via state.extra
```

Never use `Navigator.push`.
