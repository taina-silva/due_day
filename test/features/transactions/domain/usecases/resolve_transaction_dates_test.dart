import 'package:due_day/features/transactions/domain/usecases/resolve_transaction_dates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const resolve = ResolveTransactionDates();
  final today = DateTime(2026, 10, 6, 15, 30);

  group('defaultPaid', () {
    test('TRX-010: a past date is paid', () {
      expect(resolve.defaultPaid(DateTime(2026, 10, 3), today: today), isTrue);
    });

    test('TRX-010: today is paid, whatever the time of day', () {
      expect(resolve.defaultPaid(DateTime(2026, 10, 6), today: today), isTrue);
      expect(
        resolve.defaultPaid(DateTime(2026, 10, 6, 23, 59), today: today),
        isTrue,
      );
    });

    test('TRX-010: a future date is scheduled', () {
      expect(resolve.defaultPaid(DateTime(2026, 10, 7), today: today), isFalse);
    });
  });

  group('call', () {
    test('TRX-010: paid today stores paid, paidDate and dueDate', () {
      final result = resolve(date: DateTime(2026, 10, 6), paid: true);

      expect(result.paid, isTrue);
      expect(result.paidDate, DateTime(2026, 10, 6));
      expect(result.dueDate, DateTime(2026, 10, 6));
    });

    test('TRX-010: future bill is unpaid with no paidDate', () {
      final result = resolve(date: DateTime(2026, 10, 20), paid: false);

      expect(result.paid, isFalse);
      expect(result.paidDate, isNull);
      expect(result.dueDate, DateTime(2026, 10, 20));
    });

    test('TRX-010: a past bill the user turned unpaid is overdue', () {
      final result = resolve(date: DateTime(2026, 10, 3), paid: false);

      expect(result.paid, isFalse);
      expect(result.paidDate, isNull);
      expect(result.dueDate, DateTime(2026, 10, 3));
    });

    test('TRX-010: a future date the user turned paid keeps that date', () {
      final result = resolve(date: DateTime(2026, 10, 20), paid: true);

      expect(result.paid, isTrue);
      expect(result.paidDate, DateTime(2026, 10, 20));
    });
  });
}
