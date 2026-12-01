import 'dart:io';

import 'package:due_day/features/schedule/data/repositories/import_reminder_settings_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';

void main() {
  late Directory directory;
  late Box<dynamic> box;
  late ImportReminderSettingsImpl settings;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('settings_box_test');
    Hive.init(directory.path);
    box = await Hive.openBox<dynamic>('settings_box');
    settings = ImportReminderSettingsImpl(box);
  });

  tearDown(() async {
    await Hive.close();
    await directory.delete(recursive: true);
  });

  test('SET-002: the reminder is on by default', () async {
    expect(await settings.isEnabled(), isTrue);
  });

  test('SET-002: the choice survives a restart', () async {
    await settings.setEnabled(false);

    // A restart reopens the box from disk.
    await Hive.close();
    final reopened = await Hive.openBox<dynamic>('settings_box');

    expect(await ImportReminderSettingsImpl(reopened).isEnabled(), isFalse);
  });

  test('SCH-003: the permission is marked as requested once', () async {
    expect(await settings.wasPermissionRequested(), isFalse);

    await settings.markPermissionRequested();

    expect(await settings.wasPermissionRequested(), isTrue);
  });
}
