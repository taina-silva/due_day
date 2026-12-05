/// The account used in the last manual save, kept on this device so the next
/// form starts with it (TRX-012).
abstract class LastUsedAccountSettings {
  /// The stored account id, or null when none was saved.
  Future<String?> get();

  Future<void> set(String accountId);
}
