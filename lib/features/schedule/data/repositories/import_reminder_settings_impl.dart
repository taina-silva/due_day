import 'package:due_day/features/schedule/domain/repositories/import_reminder_settings.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

/// Hive-backed [ImportReminderSettings] on the `settings_box` box. A
/// storage failure falls back to the defaults: the reminder is a
/// convenience and must never break the app.
class ImportReminderSettingsImpl implements ImportReminderSettings {
  static const String enabledKey = 'import_reminder_enabled';
  static const String permissionRequestedKey = 'notification_permission_asked';

  final Box<dynamic> box;

  ImportReminderSettingsImpl(this.box);

  @override
  Future<bool> isEnabled() async {
    try {
      return box.get(enabledKey, defaultValue: true) as bool;
    } catch (_) {
      return true;
    }
  }

  @override
  Future<void> setEnabled(bool enabled) => box.put(enabledKey, enabled);

  @override
  Future<bool> wasPermissionRequested() async {
    try {
      return box.get(permissionRequestedKey, defaultValue: false) as bool;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> markPermissionRequested() =>
      box.put(permissionRequestedKey, true);
}
