import 'package:due_day/features/statement_import/domain/utils/text_folding.dart';

/// Recognizes card bill payment lines so they arrive as *Ignored* (IMP-008).
///
/// Matching is case- and accent-insensitive and checks the line's start.
class BillPaymentMatcher {
  const BillPaymentMatcher._();

  static const String _checkingPrefix = 'pagamento de fatura';
  static const String _cardPrefix = 'pagamento recebido';

  /// Checking statement memo for paying the card bill.
  static bool isCheckingBillPayment(String memo) =>
      _normalize(memo).startsWith(_checkingPrefix);

  /// Card bill title for the payment received.
  static bool isCardPaymentReceived(String title) =>
      _normalize(title).startsWith(_cardPrefix);

  static String _normalize(String value) =>
      foldAccents(value.trim()).replaceAll(RegExp(r'\s+'), ' ');
}
