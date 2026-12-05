import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/usecases/classify_transaction_reminders.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final usecase = ClassifyTransactionReminders();
  final now = DateTime(2026, 7, 14, 10, 0);

  TransactionEntity buildTransaction({
    String id = 'transaction-1',
    DateTime? dueDate,
    bool paid = false,
    TransactionType type = TransactionType.expense,
  }) {
    return TransactionEntity(
      id: id,
      userId: 'user-1',
      type: type,
      amount: 50.0,
      dueDate: dueDate,
      paid: paid,
      isRecurring: false,
      createdAt: now,
    );
  }

  test(
    'given an overdue unpaid expense when call is invoked then classify it as overdue with notifyAt at the due date',
    () {
      final dueDate = DateTime(2026, 7, 12);
      final transaction = buildTransaction(dueDate: dueDate);

      final result = usecase([transaction], now: now);

      expect(result, [
        TransactionReminder(
          transaction: transaction,
          urgency: ReminderUrgency.overdue,
          notifyAt: dueDate,
        ),
      ]);
    },
  );

  test(
    'given an expense due today when call is invoked then classify it as dueToday at 9:00 AM',
    () {
      final dueDate = DateTime(2026, 7, 14);
      final transaction = buildTransaction(dueDate: dueDate);

      final result = usecase([transaction], now: now);

      expect(result, [
        TransactionReminder(
          transaction: transaction,
          urgency: ReminderUrgency.dueToday,
          notifyAt: DateTime(2026, 7, 14, 9, 0),
        ),
      ]);
    },
  );

  test(
    'given an expense due in the future when call is invoked then classify it as dueTomorrow and dueToday reminders',
    () {
      final dueDate = DateTime(2026, 7, 17);
      final transaction = buildTransaction(dueDate: dueDate);

      final result = usecase([transaction], now: now);

      expect(result, [
        TransactionReminder(
          transaction: transaction,
          urgency: ReminderUrgency.dueTomorrow,
          notifyAt: DateTime(2026, 7, 16, 9, 0),
        ),
        TransactionReminder(
          transaction: transaction,
          urgency: ReminderUrgency.dueToday,
          notifyAt: DateTime(2026, 7, 17, 9, 0),
        ),
      ]);
    },
  );

  test(
    'SCH-004: given an unpaid template and an occurrence when call is invoked '
    'then both get reminders',
    () {
      final template = buildTransaction(
        id: 'template',
        dueDate: DateTime(2026, 7, 17),
      ).copyWith(isRecurring: true, frequency: TransactionFrequency.monthly);
      final occurrence = buildTransaction(
        id: 'occurrence',
        dueDate: DateTime(2026, 8, 17),
      ).copyWith(parentRecurringId: 'template');

      final result = usecase([template, occurrence], now: now);

      expect(result.map((r) => r.transaction.id).toSet(), {
        'template',
        'occurrence',
      });
    },
  );

  test('SCH-004: a reminder is schedulable only when it is not overdue and its '
      'time is still ahead', () {
    final dueToday = buildTransaction(dueDate: DateTime(2026, 7, 14));
    final dueNextWeek = buildTransaction(dueDate: DateTime(2026, 7, 21));
    final overdue = buildTransaction(dueDate: DateTime(2026, 7, 12));

    final reminders = usecase([dueToday, dueNextWeek, overdue], now: now);
    final byUrgency = {
      for (final r in reminders)
        '${r.transaction.dueDate!.day}-${r.urgency.name}': r,
    };

    // Now is 10:00, so today's 09:00 reminder is gone.
    expect(byUrgency['14-dueToday']!.isSchedulableAt(now), isFalse);
    expect(byUrgency['21-dueTomorrow']!.isSchedulableAt(now), isTrue);
    expect(byUrgency['21-dueToday']!.isSchedulableAt(now), isTrue);
    expect(byUrgency['12-overdue']!.isSchedulableAt(now), isFalse);
  });

  test(
    'SCH-004: the same transaction and urgency always give the same key',
    () {
      final tx = buildTransaction(dueDate: DateTime(2026, 7, 21));
      final first = usecase([tx], now: now);
      final second = usecase([tx], now: DateTime(2026, 7, 15, 8));

      expect(first.map((r) => r.key), second.map((r) => r.key));
      expect(first.map((r) => r.key).toSet(), hasLength(2));
    },
  );

  test(
    'given a transaction without a due date when call is invoked then it is skipped',
    () {
      final transaction = buildTransaction(dueDate: null);

      final result = usecase([transaction], now: now);

      expect(result, isEmpty);
    },
  );

  test(
    'given an already paid transaction when call is invoked then it is skipped',
    () {
      final transaction = buildTransaction(
        dueDate: DateTime(2026, 7, 14),
        paid: true,
      );

      final result = usecase([transaction], now: now);

      expect(result, isEmpty);
    },
  );

  test(
    'given a non-expense transaction when call is invoked then it is skipped',
    () {
      final transaction = buildTransaction(
        dueDate: DateTime(2026, 7, 14),
        type: TransactionType.income,
      );

      final result = usecase([transaction], now: now);

      expect(result, isEmpty);
    },
  );
}
