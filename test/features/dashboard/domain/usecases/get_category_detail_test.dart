import 'package:due_day/features/dashboard/domain/usecases/get_category_detail.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/dashboard_domain_helpers.dart';

void main() {
  final getCategoryDetail = GetCategoryDetail();
  final today = DateTime(2026, 10, 6);

  TransactionEntity expense(
    double amount,
    DateTime paidDate, {
    String? categoryId,
  }) => testTx(
    type: TransactionType.expense,
    amount: amount,
    categoryId: categoryId,
    paidDate: paidDate,
  );

  test('DSH-014: Food in September shows total, comparison, and items', () {
    final septemberFood = [
      for (var day = 1; day <= 12; day++)
        expense(
          day == 1 ? 140 : 60,
          DateTime(2026, 9, day),
          categoryId: testFood.id,
        ),
    ];
    final augustFood = expense(
      1000,
      DateTime(2026, 8, 20),
      categoryId: testFood.id,
    );
    final otherCategory = expense(
      999,
      DateTime(2026, 9, 5),
      categoryId: testBills.id,
    );

    final detail = getCategoryDetail(
      month: DateTime(2026, 9),
      today: today,
      categoryId: testFood.id,
      transactions: [...septemberFood, augustFood, otherCategory],
      categories: testCategories,
    );

    expect(detail.total, 800);
    expect(detail.previousTotal, 1000);
    expect(detail.transactions, hasLength(12));
    expect(detail.transactions.first.effectiveDate, DateTime(2026, 9, 12));
    expect(detail.transactions.last.effectiveDate, DateTime(2026, 9));
  });

  test('DSH-014: the current month compares the same period', () {
    final detail = getCategoryDetail(
      month: DateTime(2026, 10),
      today: today,
      categoryId: testFood.id,
      transactions: [
        expense(600, DateTime(2026, 10, 3), categoryId: testFood.id),
        expense(500, DateTime(2026, 9, 5), categoryId: testFood.id),
        expense(3000, DateTime(2026, 9, 20), categoryId: testFood.id),
      ],
      categories: testCategories,
    );

    expect(detail.total, 600);
    expect(detail.previousTotal, 500);
  });

  test('DSH-014: no previous spending means no comparison', () {
    final detail = getCategoryDetail(
      month: DateTime(2026, 9),
      today: today,
      categoryId: testFood.id,
      transactions: [
        expense(10, DateTime(2026, 9, 3), categoryId: testFood.id),
      ],
      categories: testCategories,
    );

    expect(detail.previousTotal, isNull);
  });

  test('DSH-014: Uncategorized groups no category and deleted categories', () {
    final noCategory = expense(30, DateTime(2026, 9, 3));
    final deleted = expense(20, DateTime(2026, 9, 4), categoryId: 'gone');
    final categorized = expense(
      500,
      DateTime(2026, 9, 5),
      categoryId: testFood.id,
    );

    final detail = getCategoryDetail(
      month: DateTime(2026, 9),
      today: today,
      categoryId: null,
      transactions: [noCategory, deleted, categorized],
      categories: testCategories,
    );

    expect(detail.total, 50);
    expect(detail.transactions, [deleted, noCategory]);
  });

  test('only paid spending expenses count', () {
    final detail = getCategoryDetail(
      month: DateTime(2026, 9),
      today: today,
      categoryId: testFood.id,
      transactions: [
        expense(10, DateTime(2026, 9, 3), categoryId: testFood.id),
        testTx(
          type: TransactionType.expense,
          amount: 99,
          categoryId: testFood.id,
          paid: false,
          dueDate: DateTime(2026, 9, 4),
        ),
        testTx(
          type: TransactionType.income,
          amount: 77,
          categoryId: testFood.id,
          paidDate: DateTime(2026, 9, 5),
        ),
      ],
      categories: testCategories,
    );

    expect(detail.total, 10);
  });
}
