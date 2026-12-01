import 'dart:async';

import 'package:due_day/core/navigation/pending_import_coordinator.dart';
import 'package:due_day/core/services/incoming_file_service.dart';
import 'package:due_day/core/services/notification_service.dart';
import 'package:due_day/features/statement_import/domain/entities/picked_statement_file.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class MockNotificationService extends Mock implements NotificationService {}

class FakeIncomingFileService implements IncomingFileService {
  final StreamController<PickedStatementFile> controller =
      StreamController<PickedStatementFile>.broadcast();
  PickedStatementFile? initialFile;

  @override
  Stream<PickedStatementFile> get files => controller.stream;

  @override
  Future<PickedStatementFile?> getInitialFile() async => initialFile;
}

void main() {
  const file = PickedStatementFile(fileName: 'a.ofx', content: 'x');

  late MockNotificationService notifications;
  late FakeIncomingFileService incoming;
  late StreamController<String> payloads;
  late PendingImportCoordinator coordinator;

  setUp(() {
    notifications = MockNotificationService();
    incoming = FakeIncomingFileService();
    payloads = StreamController<String>.broadcast();
    when(() => notifications.getLaunchPayload()).thenAnswer((_) async => null);
    when(() => notifications.payloads).thenAnswer((_) => payloads.stream);
    coordinator = PendingImportCoordinator(
      notificationService: notifications,
      incomingFileService: incoming,
    );
  });

  tearDown(() async {
    coordinator.dispose();
    await payloads.close();
    await incoming.controller.close();
  });

  test('nothing is pending at first', () async {
    await coordinator.start();

    expect(coordinator.hasPending, isFalse);
    expect(coordinator.take(), isNull);
  });

  test('IMP-017: a launch file is pending, and take() clears it', () async {
    incoming.initialFile = file;

    await coordinator.start();

    expect(coordinator.hasPending, isTrue);
    expect(coordinator.take()?.file, file);
    expect(coordinator.hasPending, isFalse);
    expect(coordinator.take(), isNull);
  });

  test('SCH-001: a launch reminder tap is pending, without a file', () async {
    when(
      () => notifications.getLaunchPayload(),
    ).thenAnswer((_) async => NotificationService.importPayload);

    await coordinator.start();

    final pending = coordinator.take();
    expect(pending, isNotNull);
    expect(pending!.file, isNull);
  });

  test('a launch file wins over a launch notification', () async {
    incoming.initialFile = file;
    when(
      () => notifications.getLaunchPayload(),
    ).thenAnswer((_) async => NotificationService.importPayload);

    await coordinator.start();

    expect(coordinator.take()?.file, file);
  });

  test('an unrelated notification payload is ignored', () async {
    when(
      () => notifications.getLaunchPayload(),
    ).thenAnswer((_) async => 'something_else');

    await coordinator.start();
    payloads.add('another');
    await Future<void>.delayed(Duration.zero);

    expect(coordinator.hasPending, isFalse);
  });

  test('files and reminder taps while running notify listeners', () async {
    await coordinator.start();
    var notified = 0;
    coordinator.addListener(() => notified++);

    incoming.controller.add(file);
    await Future<void>.delayed(Duration.zero);
    expect(coordinator.take()?.file, file);

    payloads.add(NotificationService.importPayload);
    await Future<void>.delayed(Duration.zero);
    expect(coordinator.take()?.file, isNull);

    expect(notified, 2);
  });

  test('a newer request replaces an older untaken one', () async {
    await coordinator.start();

    payloads.add(NotificationService.importPayload);
    await Future<void>.delayed(Duration.zero);
    incoming.controller.add(file);
    await Future<void>.delayed(Duration.zero);

    expect(coordinator.take()?.file, file);
  });
}
