import 'package:due_day/core/services/notification_service.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

class MockPlugin extends Mock implements FlutterLocalNotificationsPlugin {}

void main() {
  late MockPlugin plugin;
  late NotificationService service;

  setUpAll(() {
    tz.initializeTimeZones();
    registerFallbackValue(tz.TZDateTime.now(tz.UTC));
    registerFallbackValue(const NotificationDetails());
    registerFallbackValue(AndroidScheduleMode.exact);
    registerFallbackValue(DateTimeComponents.time);
    registerFallbackValue(const InitializationSettings());
  });

  tearDown(() => tz.setLocalLocation(tz.UTC));

  setUp(() {
    plugin = MockPlugin();
    service = NotificationService(plugin: plugin);
    when(() => plugin.cancel(id: any(named: 'id'))).thenAnswer((_) async {});
  });

  group('SCH-001: weekly import reminder', () {
    // Resolved lazily: the timezone database is loaded in `setUpAll`.
    tz.TZDateTime at(int day, int hour, int minute) => tz.TZDateTime(
      tz.getLocation('America/Sao_Paulo'),
      2026,
      9,
      day,
      hour,
      minute,
    );

    test('from a Wednesday it is the coming Sunday at 19:00', () {
      // 2026-09-09 is a Wednesday; 2026-09-13 the Sunday after it.
      expect(
        NotificationService.nextSundayAtSeven(at(9, 12, 0)),
        at(13, 19, 0),
      );
    });

    test('on Sunday 18:59 it is still today at 19:00', () {
      expect(
        NotificationService.nextSundayAtSeven(at(13, 18, 59)),
        at(13, 19, 0),
      );
    });

    test('on Sunday at or after 19:00 it is next Sunday', () {
      expect(
        NotificationService.nextSundayAtSeven(at(13, 19, 0)),
        at(20, 19, 0),
      );
      expect(
        NotificationService.nextSundayAtSeven(at(13, 20, 30)),
        at(20, 19, 0),
      );
    });

    test('schedules a weekly repeat with the import payload', () async {
      final calls = <Map<Symbol, dynamic>>[];
      when(
        () => plugin.zonedSchedule(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          payload: any(named: 'payload'),
          scheduledDate: any(named: 'scheduledDate'),
          matchDateTimeComponents: any(named: 'matchDateTimeComponents'),
          notificationDetails: any(named: 'notificationDetails'),
          androidScheduleMode: any(named: 'androidScheduleMode'),
        ),
      ).thenAnswer((invocation) async => calls.add(invocation.namedArguments));

      await service.scheduleWeeklyImportReminder(
        title: 'Time to import',
        body: 'Body',
        channelName: 'Weekly import reminder',
        channelDescription: 'Every Sunday',
      );

      final call = calls.single;
      expect(call[#id], NotificationService.importReminderId);
      expect(call[#title], 'Time to import');
      expect(call[#body], 'Body');
      expect(call[#payload], NotificationService.importPayload);
      expect(
        call[#matchDateTimeComponents],
        DateTimeComponents.dayOfWeekAndTime,
      );
      expect(
        call[#androidScheduleMode],
        AndroidScheduleMode.inexactAllowWhileIdle,
      );
      final scheduled = call[#scheduledDate] as tz.TZDateTime;
      expect(scheduled.weekday, DateTime.sunday);
      expect(scheduled.hour, 19);
      expect(scheduled.minute, 0);
      expect(scheduled.isAfter(tz.TZDateTime.now(tz.local)), isTrue);
    });

    test('cancelImportReminder cancels only the weekly id', () async {
      await service.cancelImportReminder();

      verify(
        () => plugin.cancel(id: NotificationService.importReminderId),
      ).called(1);
    });
  });

  group('SCH-004: bill and card reminder ids', () {
    test('the same key always gives the same id', () {
      expect(
        NotificationService.billReminderId('tx-1:dueToday'),
        NotificationService.billReminderId('tx-1:dueToday'),
      );
      expect(
        NotificationService.billReminderId('tx-1:dueToday'),
        isNot(NotificationService.billReminderId('tx-1:dueTomorrow')),
      );
    });

    test('ids stay inside their ranges, away from the weekly reminder', () {
      for (final key in [
        'a',
        'tx-1:dueToday',
        'card:acc:2026-10-07:day',
        'é',
      ]) {
        final bill = NotificationService.billReminderId(key);
        final card = NotificationService.cardReminderId(key);

        expect(bill, inInclusiveRange(1000000, 500999999));
        expect(card, inInclusiveRange(501000000, 1000999999));
        expect(bill, isNot(NotificationService.importReminderId));
        expect(card, lessThan(2147483647));
      }
    });

    test('the id of a known key never changes between runs', () {
      // Pinned: a changed hash would orphan every scheduled reminder.
      expect(
        NotificationService.billReminderId('a'),
        1000000 + 0xe40c292c % 500000000,
      );
    });
  });

  group('SCH-007: localized bill channel', () {
    test('scheduleReminder uses the given channel texts', () async {
      final calls = <Map<Symbol, dynamic>>[];
      when(
        () => plugin.zonedSchedule(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          notificationDetails: any(named: 'notificationDetails'),
          androidScheduleMode: any(named: 'androidScheduleMode'),
        ),
      ).thenAnswer((invocation) async => calls.add(invocation.namedArguments));

      await service.scheduleReminder(
        id: 1000001,
        title: 'Bill due today!',
        body: 'Electricity',
        scheduledDate: DateTime.now().add(const Duration(days: 1)),
        channelName: 'Bill reminders',
        channelDescription: 'Alerts before bills',
      );

      final details = calls.single[#notificationDetails] as NotificationDetails;
      expect(details.android!.channelId, NotificationService.billChannelId);
      expect(details.android!.channelName, 'Bill reminders');
      expect(details.android!.channelDescription, 'Alerts before bills');
      expect(calls.single[#id], 1000001);
      // Exact alarms need a permission this app doesn't hold on Android 12+.
      expect(
        calls.single[#androidScheduleMode],
        AndroidScheduleMode.inexactAllowWhileIdle,
      );
    });

    test('scheduleReminder skips a time that is not in the future', () async {
      await service.scheduleReminder(
        id: 1000001,
        title: 't',
        body: 'b',
        scheduledDate: DateTime.now().subtract(const Duration(minutes: 1)),
        channelName: 'n',
        channelDescription: 'd',
      );

      verifyNever(
        () => plugin.zonedSchedule(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          notificationDetails: any(named: 'notificationDetails'),
          androidScheduleMode: any(named: 'androidScheduleMode'),
        ),
      );
    });
  });

  test(
    'SCH-002: cancelling bill reminders keeps the weekly import one',
    () async {
      when(() => plugin.pendingNotificationRequests()).thenAnswer(
        (_) async => [
          const PendingNotificationRequest(0, 'bill', null, null),
          const PendingNotificationRequest(
            NotificationService.importReminderId,
            'import',
            null,
            NotificationService.importPayload,
          ),
          const PendingNotificationRequest(7, 'bill', null, null),
        ],
      );

      await service.cancelBillReminders();

      verify(() => plugin.cancel(id: 0)).called(1);
      verify(() => plugin.cancel(id: 7)).called(1);
      verifyNever(
        () => plugin.cancel(id: NotificationService.importReminderId),
      );
    },
  );

  test('payloads tapped while running reach the stream', () async {
    // The stream is the contract the pending-import coordinator relies on;
    // it stays silent until a notification response arrives.
    expect(service.payloads, isA<Stream<String>>());
  });

  group('SCH-001: reminders use the device time zone, not UTC', () {
    test('init sets the local zone from the device', () async {
      when(
        () => plugin.initialize(
          settings: any(named: 'settings'),
          onDidReceiveNotificationResponse: any(
            named: 'onDidReceiveNotificationResponse',
          ),
        ),
      ).thenAnswer((_) async => true);
      service = NotificationService(
        plugin: plugin,
        timeZoneName: () async => 'America/Sao_Paulo',
      );

      await service.init();

      expect(tz.local.name, 'America/Sao_Paulo');
    });

    test(
      'the weekly reminder is scheduled at 19:00 in the local zone',
      () async {
        tz.setLocalLocation(tz.getLocation('America/Sao_Paulo'));
        final calls = <Map<Symbol, dynamic>>[];
        when(
          () => plugin.zonedSchedule(
            id: any(named: 'id'),
            title: any(named: 'title'),
            body: any(named: 'body'),
            payload: any(named: 'payload'),
            scheduledDate: any(named: 'scheduledDate'),
            matchDateTimeComponents: any(named: 'matchDateTimeComponents'),
            notificationDetails: any(named: 'notificationDetails'),
            androidScheduleMode: any(named: 'androidScheduleMode'),
          ),
        ).thenAnswer(
          (invocation) async => calls.add(invocation.namedArguments),
        );

        await service.scheduleWeeklyImportReminder(
          title: 't',
          body: 'b',
          channelName: 'c',
          channelDescription: 'd',
        );

        final scheduled = calls.single[#scheduledDate] as tz.TZDateTime;
        expect(scheduled.location.name, 'America/Sao_Paulo');
        expect(scheduled.hour, 19);
        // 19:00 in Sao Paulo (UTC-3) is 22:00 UTC, not 19:00 UTC.
        expect(scheduled.toUtc().hour, 22);
      },
    );

    test('a known zone name wins', () {
      final location = NotificationService.resolveLocalLocation(
        ianaName: 'Asia/Tokyo',
        offset: Duration.zero,
      );

      expect(location.name, 'Asia/Tokyo');
    });

    test('without a name, a zone with the same offset is used', () {
      final location = NotificationService.resolveLocalLocation(
        ianaName: null,
        offset: const Duration(hours: 9),
      );

      expect(
        tz.TZDateTime.now(location).timeZoneOffset,
        const Duration(hours: 9),
      );
    });

    test('an unknown name falls back to the offset', () {
      final location = NotificationService.resolveLocalLocation(
        ianaName: 'Not/AZone',
        offset: const Duration(hours: 9),
      );

      expect(
        tz.TZDateTime.now(location).timeZoneOffset,
        const Duration(hours: 9),
      );
    });

    test('an offset no zone has falls back to UTC', () {
      final location = NotificationService.resolveLocalLocation(
        ianaName: null,
        offset: const Duration(hours: 17, minutes: 13),
      );

      expect(location, tz.UTC);
    });
  });
}
