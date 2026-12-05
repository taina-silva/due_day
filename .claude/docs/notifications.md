# Notifications

Everything is on-device. There is no push/FCM. Recipe: [add-notification](../skills/add-notification/SKILL.md).

## OS reminders

- `NotificationService` (`lib/core/services/notification_service.dart`), using `flutter_local_notifications`. The plugin is injectable for tests.
- Initializes time zones and sets `tz.local` to the device zone (otherwise it stays UTC and "Sunday 19:00" would fire at 19:00 UTC): Android answers `TimeZone.getDefault().id` on the `dueday/device` channel; without it, a zone with the device's current UTC offset is used (corrected on each start, since reminders are rescheduled then). Also requests iOS permissions. Android channels: `dueday_reminders` (bills and cards) and `dueday_import_reminder` (weekly import); both take their name and description from l10n.
- **Bill and card reminders (SCH-004, SCH-005):** `scheduleReminder(id, title, body, scheduledDate, channelName, channelDescription)` uses `zonedSchedule` (`inexactAllowWhileIdle`: exact alarms would need the `SCHEDULE_EXACT_ALARM` permission on Android 12+, and without it scheduling throws, so a reminder may arrive a few minutes after 09:00) and skips times that are not in the future. `ensureBillChannel(name, description)` creates the bill channel or renames it on a language change (SCH-007). Reminders fire at **09:00** local time:
  - **unpaid expenses** (templates and occurrences included): 1 day before and on the due day, from `ClassifyTransactionReminders` (overdue items only get an inbox entry);
  - **credit card bills** (`credit_card` accounts with a due day): 3 days before and on each of the next two due dates, from `PlanCardBillReminders`, without an amount.
- **Stable ids:** `NotificationService.billReminderId(key)` / `cardReminderId(key)` hash a key (`<transactionId>:<urgency>`, `card:<accountId>:<date>:<before|day>`) with FNV-1a into `[1000000, 501000000)` / `[501000000, 1001000000)`, always away from the weekly id (900001) and inside a 32-bit int. The same reminder always gets the same id. Don't use `String.hashCode`: it isn't stable across runs.
- **`RemindersBloc`** (`lib/features/schedule/presentation/bloc/`, provided app-wide in `main.dart`, `lazy: false`) keeps them current (SCH-006). It follows `GetTransactions()`, `GetAccounts()`, `GetCategories()` itself (never a screen's filtered list), `SettingsBloc` (language, push alerts) and `AuthBloc`. After every source has answered once it builds the whole plan (texts from l10n, amounts as `R$`, names from `TransactionEntity.displayName`) and, when it differs from the last applied plan, runs `cancelBillReminders()`, `ensureBillChannel`, then schedules and adds the inbox entries. Push off schedules nothing. Sign-out cancels everything and stops following. One event queue, so refreshes never overlap. Recurring occurrences are created at app start (`SyncRecurringTransactionsRequested`, TRX-014); their reminders follow from the transactions stream.
- **Weekly import reminder (SCH-001):** `scheduleWeeklyImportReminder(...)` uses the fixed id `NotificationService.importReminderId`, `DateTimeComponents.dayOfWeekAndTime` (every Sunday 19:00 local), `inexactAllowWhileIdle`, and payload `import`. `SettingsBloc` schedules it on start when enabled, on toggle, and again when the language changes (texts come from l10n via `resolveLocalizations`). Use cases: `ScheduleImportReminder`, `CancelImportReminder`.
- **Preference (SET-002):** `ImportReminderSettings` (Hive box `settings_box`, default on; also remembers that the permission was already requested).
- **Permission (SCH-003, Android 13+):** `requestPermission()`. Requested once after sign-in and each time the user turns the weekly reminder on. A denial never breaks anything. The manifest declares `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, and the plugin's `ScheduledNotificationReceiver` / `ScheduledNotificationBootReceiver` (without the receivers nothing scheduled is ever shown, and nothing survives a reboot).
- **`cancelBillReminders()`** cancels every pending reminder except the weekly one, which includes the sequential ids older versions used. Never call `cancelAll()`: it would remove the weekly reminder. "Delete all my data" also uses `cancelBillReminders()`.

### Tap routing

Tapping a notification publishes its payload on `NotificationService.payloads` (running app) or `getLaunchPayload()` (cold start). `PendingImportCoordinator` turns payload `import` into a pending "open the import" request; `MainWrapperPage` consumes it once the shell is on screen and the app is unlocked, and navigates to `/transactions/import`. See [navigation.md](navigation.md).

## Inbox

The "Notifications" screen (`lib/features/notifications/`) is stored locally in **Hive**, not Firestore.

- Box `notifications_box` (`Box<Map>`), opened in `injection_container.dart`.
- `NotificationsLocalDataSource`: `addNotification`, `markAsRead`, `deleteNotification`, `getNotifications()` (stream via `box.watch()`).
- `NotificationModel` serializes with `toJson`/`fromJson` (no Hive adapter).
- Keeps only the latest **100** entries per device.
- Filtered by the current Firebase user.
- `CacheException` → `CacheFailure`.
- BLoCs: `NotificationsLoadBloc` + `NotificationsActionBloc` (mark read, delete via swipe).
