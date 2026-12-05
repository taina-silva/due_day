---
name: add-notification
description: Use when triggering or scheduling on-device notifications in DueDay (payment due reminders, notification inbox entries); there is no push/FCM. Covers NotificationService scheduling, cancellation, and the Hive-backed notifications inbox.
---

# Add Notification

How it works: [notifications.md](../../docs/notifications.md). All titles and bodies come from l10n.

## OS reminder

Bill and card reminders are planned by `RemindersBloc`, which recomputes them whenever the data, the language, or the push switch changes: don't schedule them from a screen. To add a new kind, extend the plan there:

```dart
await notificationService.scheduleReminder(
  id: NotificationService.billReminderId('${transaction.id}:dueToday'), // stable
  title: l10n.reminderTitle,
  body: l10n.reminderBody(name, amount),
  scheduledDate: DateTime(due.year, due.month, due.day, 9),
  channelName: l10n.billReminderChannelName,
  channelDescription: l10n.billReminderChannelDescription,
);
```

- **Ids** come from `billReminderId(key)` / `cardReminderId(key)`: the same key always gives the same id, in its own range, away from the weekly id.
- **Channel** name and description are localized; `ensureBillChannel` renames the channel on a language change.
- **Cancelling:** `cancelBillReminders()` cancels everything except the weekly import reminder (fixed id `NotificationService.importReminderId`); `RemindersBloc` then schedules what is still pending. Never cancel everything. For a recurring reminder with its own on/off preference, follow `ScheduleImportReminder` / `ImportReminderSettings` and [notifications.md](../../docs/notifications.md).

## Inbox entry (Hive)

```dart
await sl<AddNotification>()(NotificationEntity(
  id: '${transaction.id}_due_today',
  userId: transaction.userId,
  title: l10n.transactionsNotificationDueTodayTitle,
  description: l10n.transactionsNotificationDueTodayBody(description, amount),
  timestamp: DateTime.now(),
  read: false,
  isUrgent: true,
  type: NotificationType.dueToday,
));
```

Remove entries with `DeleteNotification`. Only the latest 100 are kept.
