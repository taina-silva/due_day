import 'package:due_day/features/transactions/domain/repositories/last_used_account_settings.dart';
import 'package:hive_ce_flutter/hive_flutter.dart';

/// Hive-backed [LastUsedAccountSettings] on the `settings_box` box. A
/// storage failure reads as "none saved": the prefill is a convenience and
/// must never break the form.
class LastUsedAccountSettingsImpl implements LastUsedAccountSettings {
  static const String key = 'last_used_account_id';

  final Box<dynamic> box;

  LastUsedAccountSettingsImpl(this.box);

  @override
  Future<String?> get() async {
    try {
      return box.get(key) as String?;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> set(String accountId) async {
    try {
      await box.put(key, accountId);
    } catch (_) {
      // Nothing else to do: the next form just starts without an account.
    }
  }
}
