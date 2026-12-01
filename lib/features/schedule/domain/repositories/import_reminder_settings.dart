/// On-device preferences of the weekly import reminder (SET-002, SCH-003).
abstract class ImportReminderSettings {
  /// On by default.
  Future<bool> isEnabled();
  Future<void> setEnabled(bool enabled);

  /// Whether the notification permission was already requested after
  /// sign-in, so it is asked only once (SCH-003).
  Future<bool> wasPermissionRequested();
  Future<void> markPermissionRequested();
}
