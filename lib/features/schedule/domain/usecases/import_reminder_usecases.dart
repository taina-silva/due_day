import 'package:due_day/core/services/notification_service.dart';

/// Schedules the weekly import reminder with already-localized texts
/// (SCH-001).
class ScheduleImportReminder {
  final NotificationService notificationService;

  ScheduleImportReminder(this.notificationService);

  Future<void> call({
    required String title,
    required String body,
    required String channelName,
    required String channelDescription,
  }) => notificationService.scheduleWeeklyImportReminder(
    title: title,
    body: body,
    channelName: channelName,
    channelDescription: channelDescription,
  );
}

class CancelImportReminder {
  final NotificationService notificationService;

  CancelImportReminder(this.notificationService);

  Future<void> call() => notificationService.cancelImportReminder();
}

/// Requests the OS notification permission (SCH-003).
class RequestNotificationPermission {
  final NotificationService notificationService;

  RequestNotificationPermission(this.notificationService);

  Future<bool> call() => notificationService.requestPermission();
}
