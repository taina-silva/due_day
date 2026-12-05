# Tasks — 0002

Prerequisite: `0001` applied.

## 1. Domain
- [x] 1.1 `normalizeMemoKey(memo, isExpense)` in `statement_import/domain/utils` (pure, accent/prefix/installment rules) (CAT-005)
- [x] 1.2 `CategoryRuleEntity { key, categoryId, updatedAt }` + `CategoryRuleRepository` contract in `categories`: `getRules()` only; rule writes go through the import batch (CAT-006)
- [x] 1.3 `ImportReviewItem`: add `ruleKey`, `matchCandidates` (List<TransactionEntity>), `matchedTransactionId` (null = import as new); copyWith able to clear nullable fields (IMP-014…IMP-016)
- [x] 1.4 `FindMatchCandidates` pure helper: expense, unpaid, `!isRecurring`, ±5 days on `dueDate`, ±15% amount, sort by date then amount distance; one-to-one assignment across items (IMP-014)
- [x] 1.5 `BuildReviewList`: inject `CategoryRuleRepository`, `CategoryRepository`, `TransactionRepository`; apply rules over IMP-008 suggestion, drop rules to deleted categories, attach candidates and pre-link first (IMP-011, IMP-014, IMP-015)
- [x] 1.6 `ConfirmImport`: split into create vs. mark-paid (statement date, amount, account, `externalId`, `importSource`; keep category unless changed); collect rules for categorized items with a key (IMP-012, IMP-015, IMP-010)
- [x] 1.7 `StatementImportRepository.confirmImport(toCreate, toMarkPaid, rules)` contract; `ImportSummary.matchedCount` (IMP-010, IMP-019)
- [x] 1.8 `ImportReminderSettings` contract (`isEnabled`, `setEnabled`) + `ScheduleImportReminder` / `CancelImportReminder` use cases (SCH-001, SET-002)
- [x] 1.9 `DeleteAllUserData`: include `categoryRules` (SET-001)

## 2. Data
- [x] 2.1 `CategoryRuleModel` (freezed/json) + `CategoryRuleRemoteDataSource` at `/users/{uid}/categoryRules/{key}` (key encoded as doc id: replace `/` and `:` safely or hash) (CAT-006)
- [x] 2.2 `StatementImportRepositoryImpl.confirmImport`: one batch (≤450 writes, chunked) with creates, `update` of matched docs, rule `set`s, category counters (IMP-010, IMP-012, IMP-015)
- [x] 2.3 `UserDataRemoteDataSource.deleteAll` also deletes `categoryRules` (SET-001)
- [x] 2.4 `ImportReminderSettingsImpl` (in `schedule/data/repositories`) on a Hive box `settings_box` (default `true`; also remembers that the permission was requested) (SET-002, SCH-003)
- [x] 2.5 `NotificationService`: `scheduleWeeklyImportReminder(title, body)` (fixed id, `dayOfWeekAndTime`, `inexactAllowWhileIdle`, payload `import`); `cancelImportReminder()`; `cancelBillReminders()` replacing `cancelAll()` in bill rescheduling and in delete-all (`cancelAll` is removed so it can't wipe the weekly reminder); injectable plugin for tests; `onDidReceiveNotificationResponse` + `getNotificationAppLaunchDetails` exposed as a payload stream; `requestPermission()`; localized channel for this reminder (SCH-001…SCH-003)
- [x] 2.6 Android: intent filters (`VIEW`, `SEND`) in `AndroidManifest.xml`; `MainActivity.kt` `MethodChannel` `dueday/incoming_file` returning `{name, bytes}` for initial and new intents (`onNewIntent`), read via `contentResolver` (IMP-017)
- [x] 2.7 `IncomingFileService` (Dart side of the channel) decoding with the same UTF-8/Latin-1 helper as the picker (IMP-017, IMP-002)

## 3. Presentation
- [x] 3.1 `StatementImportBloc`: `IncomingFileReceived(PickedStatementFile)` starts at parsing; `ItemMatchChanged(index, transactionId?)`; category assign clears from Uncategorized (IMP-013, IMP-016, IMP-017)
- [x] 3.2 `ImportReviewList`: sections Uncategorized (count) → Categorized → Already imported, keeping original indices (IMP-013)
- [x] 3.3 `ImportReviewItemTile`: match chip "Pays … · date"; tap → bottom sheet with candidates + "Not this one" (≥44×44, l10n) (IMP-015, IMP-016)
- [x] 3.4 Import account picker: "+ New account" row → `AddEditAccountBottomSheet` with type preselected; returns the created account (IMP-018)
- [x] 3.5 Success message with matched count (IMP-019)
- [x] 3.6 Settings: "Weekly import reminder" switch in `NotificationSettings`, wired to `SettingsBloc` (persisted, schedules/cancels, requests permission) (SET-002, SCH-003)
- [x] 3.7 Routing: incoming file and notification payload `import` → `/transactions/import` (with `extra` file); pending file held until authenticated/unlocked (IMP-017, SCH-001)

## 4. Wiring & l10n
- [x] 4.1 DI: rule datasource/repository, `BuildReviewList` new deps, reminder settings, incoming file service, `settings_box` open in `injection_container.dart`
- [x] 4.2 App start: schedule weekly reminder if enabled; request permission once after sign-in; reschedule on language change (SCH-001, SCH-003)
- [x] 4.3 ARB (en + pt): Uncategorized/Categorized section titles, match chip, candidates sheet + "Not this one", "+ New account", summary with matched, reminder title/body/channel, settings toggle label/description

## 5. Tests
- [x] 5.1 `normalize_memo_key_test`: each CAT-005 scenario + prefixes, digits, empty result
- [x] 5.2 `find_match_candidates_test`: in/out of ±5 days and ±15% boundaries, income ignored, paid/template excluded, sorting, one-to-one assignment (IMP-014)
- [x] 5.3 `build_review_list_test`: rule applied, rule beats IMP-008, deleted category ignored, duplicates untouched, first candidate pre-linked (IMP-011, IMP-015)
- [x] 5.4 `confirm_import_test`: rules for categorized only, overwrite, uncategorized keeps rule, matched → mark-paid fields, "Not this one" creates, summary counts (IMP-012, IMP-015, IMP-016, IMP-019)
- [x] 5.5 Repository/datasource tests: single batch with creates + updates + rules, chunking, no account writes (IMP-010); delete-all includes rules (SET-001)
- [x] 5.6 `statement_import_bloc_test`: incoming file flow, match change, category assign (IMP-013, IMP-016, IMP-017)
- [x] 5.7 Widget tests: section order and counts (IMP-013); match sheet (IMP-016); "+ New account" returns to review (IMP-018); settings toggle (SET-002)
- [x] 5.8 Reminder: settings datasource default/persist; bill reschedule doesn't cancel the weekly id (SCH-002) with a mocked plugin wrapper

## 6. Docs & specs
- [x] 6.1 `.claude/docs/firestore.md`: `categoryRules` schema, import batch content, delete-all
- [x] 6.2 `.claude/docs/notifications.md`: weekly reminder, payload routing, permission, `cancelBillReminders`; `add-notification` skill if the recipe changes
- [x] 6.3 `.claude/docs/navigation.md`: incoming file / notification → import
- [x] 6.4 Merge delta into `specs/capabilities/{categories,statement-import,settings}.md`; create `schedule-and-reminders.md`
- [x] 6.5 Move change to `specs/changes/archive/`, `Status: done`

## 7. Verification
- [x] 7.1 `fvm dart run build_runner build --delete-conflicting-outputs`
- [x] 7.2 `fvm dart format .` and `fvm flutter analyze` clean
- [x] 7.3 `fvm flutter test` green
- [ ] 7.4 Manual on Android: open an OFX from Gmail (cold + warm) and share a CSV from Files; categorize, re-import a newer statement → same merchants pre-categorized; schedule a bill, import its payment → matched, no duplicate; set device to Sunday 18:59 → reminder appears and opens import; toggle off → none

## Notes

- `getUnpaidExpenses` (`TransactionRepository` / remote data source) was added for matching: it reads only `type == expense` and `paid == false` instead of every transaction.
- The match chooser (`ImportMatchBottomSheet`) is a new widget; choosing a candidate also adopts its category (`ItemMatchChanged.category`).
- IMP-014 wording fixed to "±15% of the scheduled amount" (the scenario's R$ 210 vs R$ 180 = +16.7% only holds that way). SET-001's old scenarios were kept when the delta was merged.
- `firestore.rules` gained a `categoryRules` block. **It must be deployed** (`firebase deploy --only firestore:rules`) before the import can read or write rules.

- Review fixes: the weekly reminder now runs in the device time zone (`tz.local` was UTC), the plugin's `ScheduledNotificationReceiver` / `ScheduledNotificationBootReceiver` are declared in the manifest, the VIEW filter lost `BROWSABLE` and `file`, shared files are read with a size cap, and switching match candidates no longer carries the previous candidate's category.
- `flutter build apk --debug` succeeds; the Android behaviors (open with, share, reminder, permission) are still unchecked on a device (7.4).

## Follow-ups

- Manual device check (7.4) is still pending: Android open-with/share (cold + warm), Sunday reminder and notification permission can't be exercised by tests.
- Import writes are chunked (450) with category counters last: if a later chunk fails and the user retries, already-written items are skipped as duplicates and their counters are not incremented. Counters use `merge`, so a category deleted mid-review would get a bare `transactionCount` document (design from 0001).
- A pending import survives sign-out/sign-in as the next user; the coordinator is not cleared on sign-out.
- Bill reminders use `exactAllowWhileIdle` with no `SCHEDULE_EXACT_ALARM`/`USE_EXACT_ALARM` permission (pre-existing); likely throws on Android 12+.
- Biometric lock sits inside `MainWrapperPage`, so root routes (`/profile`, `/transactions/import`) opened before backgrounding stay on top of the lock overlay. Pre-existing; the pending-import flow itself waits for the unlock.
