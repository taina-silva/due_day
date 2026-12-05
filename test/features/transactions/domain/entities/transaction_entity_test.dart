import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TransactionEntity build({
    String? description,
    String? notes,
    bool isRecurring = false,
    TransactionFrequency frequency = TransactionFrequency.none,
    String? parentRecurringId,
  }) {
    return TransactionEntity(
      id: 'tx-1',
      userId: 'user-1',
      type: TransactionType.expense,
      amount: 10,
      paid: false,
      isRecurring: isRecurring,
      frequency: frequency,
      description: description,
      notes: notes,
      parentRecurringId: parentRecurringId,
      createdAt: DateTime(2026, 10, 1),
    );
  }

  group('displayName', () {
    test('TRX-013: the description comes first', () {
      expect(
        build(
          description: ' Bakery ',
          notes: 'Old',
        ).displayName(categoryName: 'Food'),
        'Bakery',
      );
    });

    test('TRX-013: a legacy item falls back to its notes', () {
      expect(
        build(
          notes: 'Compra no débito - PADARIA',
        ).displayName(categoryName: 'Food'),
        'Compra no débito - PADARIA',
      );
    });

    test('TRX-013: a legacy item without text shows its category', () {
      expect(build(notes: '  ').displayName(categoryName: 'Food'), 'Food');
    });

    test('TRX-013: nothing at all is null, for the generic label', () {
      expect(build().displayName(), isNull);
      expect(
        build(description: '', notes: '').displayName(categoryName: ''),
        isNull,
      );
    });
  });

  group('templates', () {
    test('a monthly or yearly template generates occurrences', () {
      for (final frequency in [
        TransactionFrequency.monthly,
        TransactionFrequency.yearly,
      ]) {
        final tx = build(isRecurring: true, frequency: frequency);
        expect(tx.isTemplate, isTrue);
        expect(tx.generatesOccurrences, isTrue);
        expect(tx.isLegacyTemplate, isFalse);
      }
    });

    test('a weekly or bi-weekly template is legacy', () {
      for (final frequency in [
        TransactionFrequency.weekly,
        TransactionFrequency.biWeekly,
      ]) {
        final tx = build(isRecurring: true, frequency: frequency);
        expect(tx.isLegacyTemplate, isTrue);
        expect(tx.generatesOccurrences, isFalse);
      }
    });

    test('an occurrence and a plain transaction are not templates', () {
      expect(build(parentRecurringId: 'rent').isTemplate, isFalse);
      expect(build().isTemplate, isFalse);
      expect(build().isLegacyTemplate, isFalse);
    });
  });
}
