import 'package:due_day/features/categories/domain/entities/system_categories.dart';
import 'package:due_day/features/dashboard/domain/usecases/project_recurring_occurrences.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/dashboard_domain_helpers.dart';

void main() {
  final project = ProjectRecurringOccurrences();

  TransactionEntity template({
    String id = 'rent',
    TransactionFrequency frequency = TransactionFrequency.monthly,
    DateTime? dueDate,
    String? categoryId,
    double amount = 2000,
    TransactionType type = TransactionType.expense,
  }) => testTx(
    id: id,
    type: type,
    amount: amount,
    paid: false,
    isRecurring: true,
    frequency: frequency,
    dueDate: dueDate ?? DateTime(2026, 8, 10),
    categoryId: categoryId,
    notes: 'Rent',
  );

  List<TransactionEntity> run(
    DateTime month,
    List<TransactionEntity> transactions,
  ) => project(
    month: month,
    transactions: transactions,
    categories: testCategories,
  );

  test('DSH-011: a monthly template is projected in a later month', () {
    final result = run(DateTime(2026, 11), [template()]);

    expect(result, hasLength(1));
    expect(result.single.id, 'projected:rent:2026-11');
    expect(result.single.isProjected, isTrue);
    expect(result.single.amount, 2000);
    expect(result.single.paid, isFalse);
    expect(result.single.dueDate, DateTime(2026, 11, 10));
    expect(result.single.notes, 'Rent');
  });

  test('DSH-011: nothing is projected in or before the template month', () {
    expect(run(DateTime(2026, 8), [template()]), isEmpty);
    expect(run(DateTime(2026, 7), [template()]), isEmpty);
  });

  test('DSH-011: an existing instance replaces the estimate', () {
    final instance = testTx(
      type: TransactionType.expense,
      amount: 2000,
      paid: false,
      parentRecurringId: 'rent',
      dueDate: DateTime(2026, 10, 10),
    );

    expect(run(DateTime(2026, 10), [template(), instance]), isEmpty);
    expect(run(DateTime(2026, 11), [template(), instance]), hasLength(1));
  });

  test('DSH-011: a yearly template is projected once a year', () {
    final ipva = template(
      id: 'ipva',
      frequency: TransactionFrequency.yearly,
      dueDate: DateTime(2026, 1, 20),
      amount: 1200,
    );

    expect(
      run(DateTime(2027, 1), [ipva]).single.dueDate,
      DateTime(2027, 1, 20),
    );
    for (var month = 1; month <= 12; month++) {
      expect(run(DateTime(2026, month), [ipva]), isEmpty);
    }
    for (var month = 2; month <= 12; month++) {
      expect(run(DateTime(2027, month), [ipva]), isEmpty);
    }
  });

  test('DSH-011: day 31 is clamped to the last day of the month', () {
    final result = run(DateTime(2026, 11), [
      template(dueDate: DateTime(2026, 8, 31)),
    ]);

    expect(result.single.dueDate, DateTime(2026, 11, 30));
  });

  test('DSH-011: weekly and bi-weekly templates are not projected', () {
    expect(
      run(DateTime(2026, 11), [
        template(frequency: TransactionFrequency.weekly),
        template(id: 'b', frequency: TransactionFrequency.biWeekly),
      ]),
      isEmpty,
    );
  });

  test('DSH-011: investment, ignored, and income templates are skipped', () {
    expect(
      run(DateTime(2026, 11), [
        template(categoryId: SystemCategories.investmentId),
        template(id: 'i', categoryId: SystemCategories.ignoredId),
        template(id: 'inc', type: TransactionType.income),
      ]),
      isEmpty,
    );
  });

  test('DSH-011: uncategorized and spending templates are projected', () {
    final result = run(DateTime(2026, 11), [
      template(),
      template(id: 'bills', categoryId: testBills.id),
    ]);

    expect(result.map((tx) => tx.id), [
      'projected:rent:2026-11',
      'projected:bills:2026-11',
    ]);
  });

  test('stored instances are never treated as templates', () {
    final instance = testTx(
      type: TransactionType.expense,
      amount: 10,
      paid: false,
      parentRecurringId: 'rent',
      dueDate: DateTime(2026, 9, 10),
    );

    expect(run(DateTime(2026, 11), [instance]), isEmpty);
  });
}
