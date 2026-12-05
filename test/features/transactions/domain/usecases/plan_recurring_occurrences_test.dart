import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/usecases/plan_recurring_occurrences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final plan = PlanRecurringOccurrences();
  final today = DateTime(2026, 10, 6);

  TransactionEntity template({
    required DateTime due,
    String id = 'rent',
    TransactionFrequency frequency = TransactionFrequency.monthly,
    bool paid = false,
  }) {
    return TransactionEntity(
      id: id,
      userId: 'user-1',
      type: TransactionType.expense,
      amount: 2000,
      category: 'housing',
      accountFrom: 'acc-1',
      dueDate: due,
      paid: paid,
      paidDate: paid ? due : null,
      isRecurring: true,
      frequency: frequency,
      description: 'Rent',
      notes: 'Flat 3',
      createdAt: due,
    );
  }

  TransactionEntity occurrence(String parent, DateTime due) {
    return TransactionEntity(
      id: 'occ-${due.year}-${due.month}',
      userId: 'user-1',
      type: TransactionType.expense,
      amount: 2000,
      dueDate: due,
      paid: false,
      isRecurring: false,
      parentRecurringId: parent,
      createdAt: due,
    );
  }

  List<DateTime> dueDates(List<TransactionEntity> planned) =>
      planned.map((tx) => tx.dueDate!).toList();

  test('TRX-014: rent through next month', () {
    final planned = plan(
      transactions: [template(due: DateTime(2026, 8, 10))],
      today: today,
    );

    expect(dueDates(planned), [
      DateTime(2026, 9, 10),
      DateTime(2026, 10, 10),
      DateTime(2026, 11, 10),
    ]);
  });

  test('TRX-014: occurrences are unpaid copies that never repeat', () {
    final planned = plan(
      transactions: [template(due: DateTime(2026, 8, 10), paid: true)],
      today: today,
    );

    expect(planned, isNotEmpty);
    for (final tx in planned) {
      expect(tx.paid, isFalse);
      expect(tx.paidDate, isNull);
      expect(tx.isRecurring, isFalse);
      expect(tx.frequency, TransactionFrequency.none);
      expect(tx.parentRecurringId, 'rent');
      expect(tx.type, TransactionType.expense);
      expect(tx.amount, 2000);
      expect(tx.description, 'Rent');
      expect(tx.notes, 'Flat 3');
      expect(tx.category, 'housing');
      expect(tx.accountFrom, 'acc-1');
    }
    expect(planned.map((tx) => tx.id).toSet(), hasLength(planned.length));
  });

  test('TRX-014: occurrence ids are derived from template and month', () {
    final planned = plan(
      transactions: [template(due: DateTime(2026, 8, 10))],
      today: today,
    );

    expect(planned.map((tx) => tx.id), [
      'rent_202609',
      'rent_202610',
      'rent_202611',
    ]);
  });

  test('TRX-014: no duplicates when the occurrences already exist', () {
    final transactions = [
      template(due: DateTime(2026, 8, 10)),
      occurrence('rent', DateTime(2026, 9, 10)),
      occurrence('rent', DateTime(2026, 10, 10)),
      occurrence('rent', DateTime(2026, 11, 10)),
    ];

    expect(
      plan(transactions: transactions, today: DateTime(2026, 10, 7)),
      isEmpty,
    );
  });

  test('TRX-014: only the missing months are created', () {
    final transactions = [
      template(due: DateTime(2026, 8, 10)),
      occurrence('rent', DateTime(2026, 10, 12)), // moved within the month
    ];

    expect(dueDates(plan(transactions: transactions, today: today)), [
      DateTime(2026, 9, 10),
      DateTime(2026, 11, 10),
    ]);
  });

  test('TRX-014: day 31 is clamped to the last day of shorter months', () {
    final planned = plan(
      transactions: [template(due: DateTime(2026, 8, 31))],
      today: today,
    );

    expect(dueDates(planned), [
      DateTime(2026, 9, 30),
      DateTime(2026, 10, 31),
      DateTime(2026, 11, 30),
    ]);
  });

  test('TRX-014: yearly template with the next year out of range', () {
    final planned = plan(
      transactions: [
        template(
          id: 'ipva',
          due: DateTime(2026, 1, 20),
          frequency: TransactionFrequency.yearly,
        ),
      ],
      today: today,
    );

    expect(planned, isEmpty);
  });

  test('TRX-014: yearly template creates the missed years', () {
    final planned = plan(
      transactions: [
        template(
          id: 'ipva',
          due: DateTime(2024, 10, 20),
          frequency: TransactionFrequency.yearly,
        ),
      ],
      today: today,
    );

    expect(dueDates(planned), [DateTime(2025, 10, 20), DateTime(2026, 10, 20)]);
  });

  test('TRX-014: at the end of December the window reaches into January', () {
    final planned = plan(
      transactions: [template(due: DateTime(2026, 11, 5))],
      today: DateTime(2026, 12, 20),
    );

    expect(dueDates(planned), [DateTime(2026, 12, 5), DateTime(2027, 1, 5)]);
  });

  test('TRX-014: weekly and bi-weekly templates are ignored', () {
    final planned = plan(
      transactions: [
        template(
          id: 'w',
          due: DateTime(2026, 8, 10),
          frequency: TransactionFrequency.weekly,
        ),
        template(
          id: 'b',
          due: DateTime(2026, 8, 10),
          frequency: TransactionFrequency.biWeekly,
        ),
      ],
      today: today,
    );

    expect(planned, isEmpty);
  });

  test('TRX-014: a template due next month gets nothing before it', () {
    final planned = plan(
      transactions: [template(due: DateTime(2026, 11, 10))],
      today: today,
    );

    expect(planned, isEmpty);
  });

  test('TRX-014: occurrences and plain transactions are not templates', () {
    final planned = plan(
      transactions: [
        occurrence('rent', DateTime(2026, 9, 10)),
        template(due: DateTime(2026, 9, 10)).copyWith(isRecurring: false),
      ],
      today: today,
    );

    expect(planned, isEmpty);
  });
}
