# Notifications

Everything is on-device. There is no push/FCM. Recipe: [add-notification](../skills/add-notification/SKILL.md).

## OS reminders

- `NotificationService` (`lib/core/services/notification_service.dart`), using `flutter_local_notifications`. The plugin is injectable for tests.
- Initializes time zones and sets `tz.local` to the device zone (otherwise it stays UTC and "Sunday 19:00" would fire at 19:00 UTC): Android answers `TimeZone.getDefault().id` on the `dueday/device` channel; without it, a zone with the device's current UTC offset is used (corrected on each start, since reminders are rescheduled then). Also requests iOS permissions. Android channels: `dueday_reminders` (bills) and `dueday_import_reminder` (weekly import, localized name).
- **Bill reminders:** `scheduleTransactionReminder(id, title, body, scheduledDate)` uses `zonedSchedule` (exact, allow while idle) and skips dates in the past. Ids are small sequential numbers. `TransactionLoadBloc` reschedules them when transactions load: `cancelBillReminders()` (cancels every pending reminder **except** the weekly one), then schedules again.
- **Weekly import reminder (SCH-001):** `scheduleWeeklyImportReminder(...)` uses the fixed id `NotificationService.importReminderId`, `DateTimeComponents.dayOfWeekAndTime` (every Sunday 19:00 local), `inexactAllowWhileIdle`, and payload `import`. `SettingsBloc` schedules it on start when enabled, on toggle, and again when the language changes (texts come from l10n via `resolveLocalizations`). Use cases: `ScheduleImportReminder`, `CancelImportReminder`.
- **Preference (SET-002):** `ImportReminderSettings` (Hive box `settings_box`, default on; also remembers that the permission was already requested).
- **Permission (SCH-003, Android 13+):** `requestPermission()`. Requested once after sign-in and each time the user turns the weekly reminder on. A denial never breaks anything. The manifest declares `POST_NOTIFICATIONS`, `RECEIVE_BOOT_COMPLETED`, and the plugin's `ScheduledNotificationReceiver` / `ScheduledNotificationBootReceiver` (without the receivers nothing scheduled is ever shown, and nothing survives a reboot).
- **Never call `cancelAll()` for bills:** it would remove the weekly reminder. "Delete all my data" also uses `cancelBillReminders()`.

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
