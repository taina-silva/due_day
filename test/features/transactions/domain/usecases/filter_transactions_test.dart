import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_filter.dart';
import 'package:due_day/features/transactions/domain/usecases/filter_transactions.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../dashboard/helpers/dashboard_domain_helpers.dart';

void main() {
  final filterTransactions = FilterTransactions();

  List<TransactionEntity> run(
    List<TransactionEntity> transactions,
    TransactionFilter filter,
  ) => filterTransactions(
    transactions: transactions,
    categories: testCategories,
    filter: filter,
  );

  TransactionEntity expense(
    DateTime date, {
    String? categoryId,
    String? notes,
    String? description,
    String? accountFrom,
    double amount = 10,
  }) => testTx(
    type: TransactionType.expense,
    amount: amount,
    categoryId: categoryId,
    paidDate: date,
    notes: notes,
    description: description,
    accountFrom: accountFrom,
  );

  final september = DateTime(2026, 9);

  group('TRX-005: month and order', () {
    test('only the month by effective date, newest first', () {
      final early = expense(DateTime(2026, 9, 2));
      final late = expense(DateTime(2026, 9, 28));
      final october = expense(DateTime(2026, 10, 1));
      // Created in October but paid in September: September counts.
      final paidEarlier = testTx(
        type: TransactionType.expense,
        amount: 5,
        paidDate: DateTime(2026, 9, 15),
        createdAt: DateTime(2026, 10, 3),
      );

      final result = run([
        early,
        october,
        late,
        paidEarlier,
      ], TransactionFilter.forMonth(september));

      expect(result, [late, paidEarlier, early]);
    });

    test('TRX-006: "All months" lists everything', () {
      final a = expense(DateTime(2026, 9, 2));
      final b = expense(DateTime(2025, 1, 2));

      expect(run([a, b], const TransactionFilter()), [a, b]);
    });

    test('TRX-002: a legacy transfer is still listed', () {
      final transfer = testTx(
        type: TransactionType.transfer,
        amount: 100,
        paidDate: DateTime(2026, 9, 10),
      );

      expect(run([transfer], TransactionFilter.forMonth(september)), [
        transfer,
      ]);
    });
  });

  group('TRX-006: filters', () {
    test('TRX-006: month, category, and account combine with AND', () {
      final match = List.generate(
        5,
        (i) => expense(
          DateTime(2026, 9, 1 + i),
          categoryId: testFood.id,
          accountFrom: 'nubank-card',
        ),
      );
      final otherAccount = List.generate(
        2,
        (i) => expense(
          DateTime(2026, 9, 10 + i),
          categoryId: testFood.id,
          accountFrom: 'nubank',
        ),
      );
      final otherCategory = expense(
        DateTime(2026, 9, 20),
        categoryId: testBills.id,
        accountFrom: 'nubank-card',
      );

      final result = run(
        [...match, ...otherAccount, otherCategory],
        TransactionFilter(
          month: september,
          categoryId: testFood.id,
          accountId: 'nubank-card',
        ),
      );

      expect(result, hasLength(5));
    });

    test('TRX-006: the account filter matches money in or out', () {
      final out = expense(DateTime(2026, 9, 2), accountFrom: 'acc');
      final incoming = testTx(
        type: TransactionType.income,
        amount: 5,
        paidDate: DateTime(2026, 9, 3),
        accountTo: 'acc',
      );
      final other = expense(DateTime(2026, 9, 4), accountFrom: 'other');

      final result = run([
        out,
        incoming,
        other,
      ], const TransactionFilter(accountId: 'acc'));

      expect(result, [incoming, out]);
    });

    test('TRX-006: the type filter keeps only income or only expenses', () {
      final spent = expense(DateTime(2026, 9, 2));
      final earned = testTx(
        type: TransactionType.income,
        amount: 5,
        paidDate: DateTime(2026, 9, 3),
      );

      expect(
        run([
          spent,
          earned,
        ], const TransactionFilter(type: TransactionType.income)),
        [earned],
      );
      expect(
        run([
          spent,
          earned,
        ], const TransactionFilter(type: TransactionType.expense)),
        [spent],
      );
    });

    test('TRX-006: Uncategorized lists a deleted category too', () {
      final none = expense(DateTime(2026, 9, 2));
      final deleted = expense(DateTime(2026, 9, 3), categoryId: 'gone');
      final food = expense(DateTime(2026, 9, 4), categoryId: testFood.id);
      final system = expense(
        DateTime(2026, 9, 5),
        categoryId: testInvestment.id,
      );

      final result = run([
        none,
        deleted,
        food,
        system,
      ], const TransactionFilter(uncategorizedOnly: true));

      expect(result, [deleted, none]);
    });

    test('TRX-006: clearing returns the plain current-month view', () {
      final inMonth = expense(DateTime(2026, 10, 2), categoryId: testFood.id);
      final other = expense(DateTime(2026, 10, 3), categoryId: testBills.id);

      final result = run([
        inMonth,
        other,
      ], TransactionFilter.forMonth(DateTime(2026, 10, 15)));

      expect(result, [other, inMonth]);
    });
  });

  group('TRX-007: search', () {
    test('TRX-007: ignores case and accents', () {
      final bakery = expense(
        DateTime(2026, 9, 2),
        notes: 'Compra no débito - PADARIA SÃO JOÃO',
      );
      final other = expense(DateTime(2026, 9, 3), notes: 'Uber');

      expect(
        run([bakery, other], const TransactionFilter(query: 'padaria sao')),
        [bakery],
      );
      expect(run([bakery, other], const TransactionFilter(query: 'SÃO joão')), [
        bakery,
      ]);
    });

    test('TRX-007: the description is searched, ignoring case and accents', () {
      final bakery = expense(
        DateTime(2026, 9, 2),
        description: 'Compra no débito - PADARIA SÃO JOÃO',
      );
      final other = expense(DateTime(2026, 9, 3), description: 'Uber');

      expect(
        run([bakery, other], const TransactionFilter(query: 'padaria sao')),
        [bakery],
      );
    });

    test('TRX-007: legacy notes are searched when there is no description', () {
      final legacy = expense(DateTime(2026, 9, 2), notes: 'Uber trip');
      final other = expense(DateTime(2026, 9, 3), description: 'Padaria');

      expect(run([legacy, other], const TransactionFilter(query: 'uber')), [
        legacy,
      ]);
    });

    test('TRX-007: the description wins over the notes', () {
      final tx = expense(
        DateTime(2026, 9, 2),
        description: 'Padaria',
        notes: 'Uber',
      );

      expect(run([tx], const TransactionFilter(query: 'uber')), isEmpty);
      expect(run([tx], const TransactionFilter(query: 'padaria')), [tx]);
    });

    test('TRX-007: without text, the category name is searched', () {
      final noNotes = expense(DateTime(2026, 9, 2), categoryId: testFood.id);
      final other = expense(DateTime(2026, 9, 3), notes: 'Uber');

      expect(run([noNotes, other], const TransactionFilter(query: 'cat-fo')), [
        noNotes,
      ]);
    });

    test('TRX-007: empty text means no search', () {
      final a = expense(DateTime(2026, 9, 2), notes: 'Uber');

      expect(run([a], const TransactionFilter(query: '   ')), [a]);
    });

    test('TRX-007: search combines with the month filter', () {
      final inMonth = expense(DateTime(2026, 9, 2), notes: 'Padaria');
      final elsewhere = expense(DateTime(2026, 8, 2), notes: 'Padaria');

      expect(
        run([
          inMonth,
          elsewhere,
        ], TransactionFilter(month: september, query: 'padaria')),
        [inMonth],
      );
      expect(
        run([inMonth, elsewhere], const TransactionFilter(query: 'padaria')),
        [inMonth, elsewhere],
      );
    });

    test('TRX-007: no match gives an empty list', () {
      final a = expense(DateTime(2026, 9, 2), notes: 'Uber');

      expect(run([a], const TransactionFilter(query: 'zzz')), isEmpty);
    });
  });
}
