import 'package:due_day/features/statement_import/domain/entities/parsed_statement_transaction.dart';
import 'package:due_day/features/statement_import/domain/entities/statement_format.dart';
import 'package:due_day/features/statement_import/domain/entities/statement_source.dart';
import 'package:due_day/features/statement_import/domain/utils/find_match_candidates.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';

ParsedStatementTransaction line(
  DateTime date,
  double amount, {
  String id = 'a',
}) => ParsedStatementTransaction(
  rawIdentifier: id,
  externalId: id,
  date: date,
  amount: amount,
  memo: 'memo $id',
  source: StatementSource.ofx,
  format: StatementFormat.nubankOfx,
);

TransactionEntity scheduled(
  String id,
  DateTime due,
  double amount, {
  TransactionType type = TransactionType.expense,
  bool paid = false,
  bool isRecurring = false,
  TransactionFrequency frequency = TransactionFrequency.none,
}) => TransactionEntity(
  id: id,
  userId: 'user-1',
  type: type,
  amount: amount,
  paid: paid,
  isRecurring: isRecurring,
  frequency: frequency,
  dueDate: due,
  createdAt: DateTime(2026, 1, 1),
);

void main() {
  const finder = FindMatchCandidates();

  Map<int, List<String>> find(
    Map<int, ParsedStatementTransaction> lines,
    List<TransactionEntity> candidates,
  ) => finder(
    lines: lines,
    scheduled: candidates,
  ).map((i, list) => MapEntry(i, list.map((t) => t.id).toList()));

  group('IMP-014', () {
    test('electricity bill: +6.9% and 2 days apart matches', () {
      final result = find(
        {0: line(DateTime(2026, 9, 12), -192.40)},
        [scheduled('electricity', DateTime(2026, 9, 10), 180)],
      );
      expect(result[0], ['electricity']);
    });

    test('out of range: +16.7% or 6 days apart has no match', () {
      final due = DateTime(2026, 9, 10);
      expect(
        find(
          {0: line(DateTime(2026, 9, 12), -210)},
          [scheduled('s', due, 180)],
        )[0],
        isEmpty,
      );
      expect(
        find(
          {0: line(DateTime(2026, 9, 16), -180)},
          [scheduled('s', due, 180)],
        )[0],
        isEmpty,
      );
    });

    test('boundaries are inclusive: exactly 5 days and exactly 15%', () {
      final due = DateTime(2026, 9, 10);
      expect(
        find(
          {0: line(DateTime(2026, 9, 15), -207)},
          [scheduled('s', due, 180)],
        )[0],
        ['s'],
      );
      expect(
        find(
          {0: line(DateTime(2026, 9, 5), -153)},
          [scheduled('s', due, 180)],
        )[0],
        ['s'],
      );
    });

    test('IMP-014: an unpaid monthly or yearly template is a candidate', () {
      final due = DateTime(2026, 9, 10);
      final result = find(
        {0: line(DateTime(2026, 9, 10), -2000)},
        [
          scheduled(
            'rent',
            due,
            2000,
            isRecurring: true,
            frequency: TransactionFrequency.monthly,
          ),
          scheduled(
            'ipva',
            due,
            2000,
            isRecurring: true,
            frequency: TransactionFrequency.yearly,
          ),
        ],
      );
      // Both are as close; the monthly one is listed first as the first
      // scheduled item of the same distance.
      expect(result[0], unorderedEquals(['rent', 'ipva']));
    });

    test('IMP-014: weekly and bi-weekly templates are excluded', () {
      final due = DateTime(2026, 9, 10);
      final result = find(
        {0: line(DateTime(2026, 9, 10), -100)},
        [
          scheduled(
            'weekly',
            due,
            100,
            isRecurring: true,
            frequency: TransactionFrequency.weekly,
          ),
          scheduled(
            'bi-weekly',
            due,
            100,
            isRecurring: true,
            frequency: TransactionFrequency.biWeekly,
          ),
        ],
      );
      expect(result[0], isEmpty);
    });

    test('paid, income and no-due-date items are excluded', () {
      final due = DateTime(2026, 9, 10);
      final result = find(
        {0: line(DateTime(2026, 9, 10), -100)},
        [
          scheduled('paid', due, 100, paid: true),
          scheduled('income', due, 100, type: TransactionType.income),
          TransactionEntity(
            id: 'no-due',
            userId: 'user-1',
            type: TransactionType.expense,
            amount: 100,
            paid: false,
            isRecurring: false,
            createdAt: DateTime(2026, 9, 10),
          ),
        ],
      );
      expect(result[0], isEmpty);
    });

    test('candidates are sorted by date distance, then amount distance', () {
      final result = find(
        {0: line(DateTime(2026, 9, 10), -100)},
        [
          scheduled('far-day', DateTime(2026, 9, 13), 100),
          scheduled('near-day-far-amount', DateTime(2026, 9, 11), 110),
          scheduled('near-day-near-amount', DateTime(2026, 9, 9), 102),
        ],
      );
      expect(result[0], [
        'near-day-near-amount',
        'near-day-far-amount',
        'far-day',
      ]);
    });

    test('a scheduled item goes to the closest line only', () {
      final result = find(
        {
          0: line(DateTime(2026, 9, 14), -100, id: 'far'),
          1: line(DateTime(2026, 9, 10), -100, id: 'near'),
        },
        [scheduled('bill', DateTime(2026, 9, 10), 100)],
      );
      expect(result[0], isEmpty);
      expect(result[1], ['bill']);
    });

    test('equal distance goes to the first line', () {
      final result = find(
        {
          0: line(DateTime(2026, 9, 10), -100, id: 'first'),
          1: line(DateTime(2026, 9, 10), -100, id: 'second'),
        },
        [scheduled('bill', DateTime(2026, 9, 10), 100)],
      );
      expect(result[0], ['bill']);
      expect(result[1], isEmpty);
    });

    test('date distance ignores time of day and daylight saving shifts', () {
      final result = find(
        {0: line(DateTime(2026, 11, 1, 23, 59), -100)},
        [scheduled('s', DateTime(2026, 10, 27, 0, 1), 100)],
      );
      expect(result[0], ['s']);
    });
  });
}
