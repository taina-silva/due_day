# Navigation

GoRouter, defined in `lib/core/navigation/app_router.dart` (`createAppRouter(authBloc)`). Recipe: [add-route](../skills/add-route/SKILL.md).

## Auth guard

`refreshListenable: GoRouterRefreshStream(authBloc.stream)` re-runs `redirect` on every auth change:

- Auth still resolving → stay on `/` (splash).
- Unauthenticated → protected routes redirect to `/login`.
- Authenticated → `/`, `/login`, `/signup` redirect to `/dashboard`.

## Structure

- **Root routes** (full screen, no bottom nav): `/`, `/login`, `/signup`, `/notifications`, `/transactions/import`. `/profile` only redirects to `/settings`.
- **Tabs** (`StatefulShellRoute.indexedStack`, each with its own navigator key, so state is kept per tab): `/dashboard` (+ `category`), `/transactions`, `/schedule`, `/settings` (+ `accounts`, `categories`).
- **Central "+"** is not a branch. `FloatingBottomNav` draws four tab items and the "+" button; `MainWrapperPage` maps the tab index to the branch index and opens `showAddActionSheet` (`lib/core/navigation/add_action_sheet.dart`): *Import statement* pushes `/transactions/import`, *Add manually* opens `AddEditTransactionBottomSheet`. The selected tab doesn't change.

A page that needs its own bottom action bar must be a root route — shell routes sit under the floating bottom nav. Sub-routes of a tab (`/settings/accounts`, `/dashboard/category`) keep the bar visible and show a back button (`CustomAppBar` reads `ModalRoute.canPop`).

## Passing parameters

Preset filters and detail arguments travel in `extra`:

- `/transactions` takes a `TransactionFilter?`. Home opens it with `context.go('/transactions', extra: TransactionFilter(month: …, uncategorizedOnly: true))` (DSH-012). The page applies a new preset when it receives a different object (`didUpdateWidget`, compared with `identical`).
- `/dashboard/category` takes a `CategoryDetailArgs` (month + nullable category id; null is the Uncategorized group).
- Switching tab from another tab uses `context.go` (e.g. `/schedule`, `/settings/categories`), not `push`: a push would place a page in a branch that isn't on screen.

## Opening the import from outside the app

Two things open `/transactions/import` without the user navigating there: a statement opened or shared with DueDay (Android `ACTION_VIEW` / `ACTION_SEND`, IMP-017) and a tap on the weekly reminder (SCH-001).

- Android: `MainActivity` reads the file through `contentResolver` and answers the `dueday/incoming_file` channel (`getInitialFile` on cold start, `onNewFile` from `onNewIntent`). `IncomingFileService` decodes it with `decodeStatementBytes` (same UTF-8/Latin-1 rule as the picker).
- `PendingImportCoordinator` (`lib/core/navigation/`) holds the request. `MainWrapperPage` pushes `/transactions/import` (the file travels in `extra` as a `PickedStatementFile`) only when the shell is mounted (signed in) and the biometric lock is open; it retries after unlock and on resume. Nothing is dropped while the app is locked or the user is signed out.
- `StatementImportPage(initialFile:)` starts at parsing, so the account picker opens straight away.

## Usage

```dart
context.go('/dashboard');                // switch tab / reset stack
context.push('/dashboard/category', extra: args); // push inside the tab
context.pop();
context.go('/transactions', extra: filter);       // pass params via state.extra
```

Never use `Navigator.push`.
