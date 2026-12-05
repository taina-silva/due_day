import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  /// Fixed id of the weekly import reminder (SCH-001). Bill and card
  /// reminder ids live in their own ranges, so they never collide with it.
  static const int importReminderId = 900001;

  /// Bill reminder ids fall in `[billIdBase, billIdBase + idRangeSize)`;
  /// card reminder ids in `[cardIdBase, cardIdBase + idRangeSize)`. Both are
  /// above the weekly reminder id and inside a 32-bit integer.
  static const int billIdBase = 1000000;
  static const int cardIdBase = 501000000;
  static const int idRangeSize = 500000000;

  /// Android channel of bill and card reminders.
  static const String billChannelId = 'dueday_reminders';

  /// Tap payload of the weekly import reminder.
  static const String importPayload = 'import';

  final FlutterLocalNotificationsPlugin _plugin;
  final StreamController<String> _payloads =
      StreamController<String>.broadcast();

  /// The device's IANA time zone id (e.g. `America/Sao_Paulo`), or null when
  /// unknown.
  final Future<String?> Function() _timeZoneName;

  NotificationService({
    FlutterLocalNotificationsPlugin? plugin,
    Future<String?> Function()? timeZoneName,
  }) : _plugin = plugin ?? FlutterLocalNotificationsPlugin(),
       _timeZoneName = timeZoneName ?? _deviceTimeZoneName;

  static Future<String?> _deviceTimeZoneName() async {
    try {
      return await const MethodChannel(
        'dueday/device',
      ).invokeMethod<String>('getTimeZone');
    } catch (_) {
      return null; // No native side (e.g. iOS): fall back to the offset.
    }
  }

  /// Payloads of notifications tapped while the app is running.
  Stream<String> get payloads => _payloads.stream;

  Future<void> init() async {
    tz.initializeTimeZones();
    // `tz.local` is UTC until set, which would make "Sunday 19:00" fire at
    // 19:00 UTC instead of the user's local time (SCH-001).
    tz.setLocalLocation(
      resolveLocalLocation(
        ianaName: await _timeZoneName(),
        offset: DateTime.now().timeZoneOffset,
      ),
    );

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const DarwinInitializationSettings initializationSettingsIOS =
        DarwinInitializationSettings(
          requestAlertPermission: true,
          requestBadgePermission: true,
          requestSoundPermission: true,
        );

    const InitializationSettings initializationSettings =
        InitializationSettings(
          android: initializationSettingsAndroid,
          iOS: initializationSettingsIOS,
        );

    await _plugin.initialize(
      settings: initializationSettings,
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload != null && payload.isNotEmpty) _payloads.add(payload);
      },
    );
  }

  /// The payload of the notification that launched the app, if any.
  Future<String?> getLaunchPayload() async {
    final details = await _plugin.getNotificationAppLaunchDetails();
    if (details == null || !details.didNotificationLaunchApp) return null;
    return details.notificationResponse?.payload;
  }

  /// Asks for the notification permission (Android 13+). Returns false when
  /// denied or unsupported; callers never depend on it (SCH-003).
  Future<bool> requestPermission() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    final granted = await android?.requestNotificationsPermission();
    return granted ?? false;
  }

  /// The id of the bill reminder identified by [key] (SCH-004). The same
  /// key always gives the same id, so rescheduling replaces it.
  static int billReminderId(String key) =>
      billIdBase + _stableHash(key) % idRangeSize;

  /// The id of the card reminder identified by [key] (SCH-005).
  static int cardReminderId(String key) =>
      cardIdBase + _stableHash(key) % idRangeSize;

  /// FNV-1a over the UTF-16 code units. Unlike `String.hashCode`, it gives
  /// the same value on every run, which stable ids need.
  static int _stableHash(String value) {
    var hash = 0x811c9dc5;
    for (final unit in value.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash;
  }

  /// Creates the bill reminders channel, or renames it when the language
  /// changed (SCH-007). Android only; a no-op elsewhere.
  Future<void> ensureBillChannel({
    required String name,
    required String description,
  }) async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await android?.createNotificationChannel(
      AndroidNotificationChannel(
        billChannelId,
        name,
        description: description,
        importance: Importance.max,
      ),
    );
  }

  /// Schedules a bill or card reminder (SCH-004, SCH-005) with already
  /// localized texts. Inexact on purpose: exact alarms need the
  /// `SCHEDULE_EXACT_ALARM` permission on Android 12+, and without it
  /// scheduling throws; the delay is a few minutes at most. [id] comes from [billReminderId] / [cardReminderId].
  /// Dates that are not in the future are skipped.
  Future<void> scheduleReminder({
    required int id,
    required String title,
    required String body,
    required DateTime scheduledDate,
    required String channelName,
    required String channelDescription,
  }) async {
    if (!scheduledDate.isAfter(DateTime.now())) return;

    await _plugin.zonedSchedule(
      id: id,
      title: title,
      body: body,
      scheduledDate: tz.TZDateTime.from(scheduledDate, tz.local),
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          billChannelId,
          channelName,
          channelDescription: channelDescription,
          importance: Importance.max,
          priority: Priority.high,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  /// Repeats every Sunday at 19:00 local time and opens the import on tap
  /// (SCH-001). Rescheduling replaces the previous one (same id).
  Future<void> scheduleWeeklyImportReminder({
    required String title,
    required String body,
    required String channelName,
    required String channelDescription,
  }) async {
    await _plugin.zonedSchedule(
      id: importReminderId,
      title: title,
      body: body,
      payload: importPayload,
      scheduledDate: nextSundayAtSeven(tz.TZDateTime.now(tz.local)),
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          'dueday_import_reminder',
          channelName,
          channelDescription: channelDescription,
        ),
        iOS: const DarwinNotificationDetails(),
      ),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
    );
  }

  Future<void> cancelImportReminder() => _plugin.cancel(id: importReminderId);

  /// Cancels every pending bill and card reminder, including the sequential
  /// ids older versions scheduled, but never the weekly import one
  /// (SCH-002, SCH-006).
  Future<void> cancelBillReminders() async {
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (request.id == importReminderId) continue;
      await _plugin.cancel(id: request.id);
    }
  }

  /// The next Sunday 19:00 strictly after [now] (SCH-001).
  static tz.TZDateTime nextSundayAtSeven(tz.TZDateTime now) {
    var candidate = tz.TZDateTime(
      now.location,
      now.year,
      now.month,
      now.day,
      19,
    );
    while (candidate.weekday != DateTime.sunday || !candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    return candidate;
  }

  /// The device's time zone: [ianaName] when it is a known zone; otherwise a
  /// zone whose current UTC offset equals [offset]; otherwise UTC. The
  /// fallback can be off across a daylight-saving change, but reminders are
  /// rescheduled on every app start, which corrects it.
  @visibleForTesting
  static tz.Location resolveLocalLocation({
    required String? ianaName,
    required Duration offset,
  }) {
    if (ianaName != null) {
      try {
        return tz.getLocation(ianaName);
      } catch (_) {
        // Unknown name: use the offset.
      }
    }
    final names = tz.timeZoneDatabase.locations.keys.toList()..sort();
    for (final name in names) {
      final location = tz.getLocation(name);
      if (tz.TZDateTime.now(location).timeZoneOffset == offset) {
        return location;
      }
    }
    return tz.UTC;
  }
}
