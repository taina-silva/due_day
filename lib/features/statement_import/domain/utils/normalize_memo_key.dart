import 'package:due_day/features/statement_import/domain/utils/text_folding.dart';

const List<String> _knownPrefixes = [
  'compra no debito -',
  'transferencia enviada pelo pix -',
  'transferencia recebida pelo pix -',
  'pagamento de boleto efetuado -',
  'transferencia enviada -',
  'transferencia recebida -',
];

final RegExp _installmentMarker = RegExp(r'\d+\s*/\s*\d+');
final RegExp _digits = RegExp(r'\d+');
final RegExp _nonLetters = RegExp(r'[^a-z]+');

/// Normalizes a statement [memo] into a categorization rule key (CAT-005).
///
/// 1. lowercase, no accents;
/// 2. a known Nubank prefix is removed;
/// 3. only the text before the first ` - ` is kept;
/// 4. digits and the installment marker `N/M` are removed;
/// 5. every non-letter becomes a space, then spaces are collapsed.
///
/// The key is prefixed with the direction (`expense:` / `income:`). Returns
/// null when the memo normalizes to nothing.
String? normalizeMemoKey(String memo, {required bool isExpense}) {
  var text = foldAccents(memo).trim();

  for (final prefix in _knownPrefixes) {
    if (text.startsWith(prefix)) {
      text = text.substring(prefix.length).trim();
      break;
    }
  }

  final separator = text.indexOf(' - ');
  if (separator >= 0) text = text.substring(0, separator);

  text = text
      .replaceAll(_installmentMarker, ' ')
      .replaceAll(_digits, ' ')
      .replaceAll(_nonLetters, ' ')
      .trim()
      .replaceAll(RegExp(r'\s+'), ' ');

  if (text.isEmpty) return null;
  return '${isExpense ? 'expense' : 'income'}:$text';
}
