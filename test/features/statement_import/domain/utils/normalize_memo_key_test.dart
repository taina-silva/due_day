import 'package:due_day/features/statement_import/domain/utils/normalize_memo_key.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  String? key(String memo, {bool isExpense = true}) =>
      normalizeMemoKey(memo, isExpense: isExpense);

  test('CAT-005: Pix to a person keeps only the name', () {
    expect(
      key(
        'Transferência enviada pelo Pix - JOÃO DA SILVA - •••.123.456-•• - '
        'NU PAGAMENTOS',
      ),
      'expense:joao da silva',
    );
  });

  test('CAT-005: card installment drops the installment part', () {
    expect(key('Loja X - Parcela 3/10'), 'expense:loja x');
  });

  test('CAT-005: same name, other direction is a different key', () {
    expect(
      key('Transferência Recebida - JOÃO DA SILVA', isExpense: false),
      'income:joao da silva',
    );
    expect(
      key('Transferência enviada - JOÃO DA SILVA'),
      'expense:joao da silva',
    );
  });

  test('CAT-005: every known prefix is removed', () {
    for (final prefix in [
      'Compra no débito -',
      'Transferência enviada pelo Pix -',
      'Transferência recebida pelo Pix -',
      'Pagamento de boleto efetuado -',
      'Transferência enviada -',
      'Transferência recebida -',
    ]) {
      expect(key('$prefix PADARIA SAO JOAO'), 'expense:padaria sao joao');
    }
  });

  test('CAT-005: accents, case and punctuation are normalized', () {
    expect(key('Açaí & Cia. (Matriz)'), 'expense:acai cia matriz');
  });

  test('CAT-005: digits and an installment marker without a dash go away', () {
    expect(key('Netflix 12345 2/12'), 'expense:netflix');
  });

  test('CAT-005: a memo without letters has no key', () {
    expect(key('12345 - 6/7'), isNull);
    expect(key('   '), isNull);
    expect(key('Compra no débito - 123'), isNull);
  });

  test('CAT-005: a memo with no known prefix keeps the text before " - "', () {
    expect(key('Uber *Trip - SAO PAULO'), 'expense:uber trip');
  });
}
