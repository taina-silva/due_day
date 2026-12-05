import 'package:due_day/core/utils/extensions/month_extension.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/domain/entities/category_kind.dart';
import 'package:due_day/features/categories/domain/entities/system_categories.dart';
import 'package:due_day/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:due_day/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late GetDashboardSummary getDashboardSummary;

  final october = DateTime(2026, 10);
  final september = DateTime(2026, 9);
  final today = DateTime(2026, 10, 6);

  CategoryEntity category(String id, CategoryKind kind) => CategoryEntity(
    id: id,
    userId: 'user-1',
    name: id,
    color: '#000000',
    icon: '0xf624',
    createdAt: DateTime(2026),
    kind: kind,
  );

  final food = category('cat-food', CategoryKind.spending);
  final bills = category('cat-bills', CategoryKind.spending);
  final salary = category('cat-salary', CategoryKind.spending);
  final investment = category(
    SystemCategories.investmentId,
    CategoryKind.investment,
  );
  final ignored = category(SystemCategories.ignoredId, CategoryKind.ignored);
  final categories = [food, bills, salary, investment, ignored];

  var seq = 0;
  TransactionEntity tx({
    required TransactionType type,
    required double amount,
    String? categoryId,
    bool paid = true,
    DateTime? paidDate,
    DateTime? dueDate,
    DateTime? createdAt,
  }) {
    seq++;
    return TransactionEntity(
      id: 'tx-$seq',
      userId: 'user-1',
      type: type,
      amount: amount,
      paid: paid,
      isRecurring: false,
      category: categoryId,
      paidDate: paidDate,
      dueDate: dueDate,
      createdAt: createdAt ?? today,
    );
  }

  DashboardSummary summarize(
    List<TransactionEntity> transactions, {
    DateTime? month,
  }) => getDashboardSummary(
    month: month ?? october,
    today: today,
    transactions: transactions,
    categories: categories,
  );

  setUp(() {
    getDashboardSummary = GetDashboardSummary();
  });

  group('TRX-003: effective date', () {
    test('imported last quarter, written today → paidDate counts', () {
      final t = tx(
        type: TransactionType.expense,
        amount: 10,
        paidDate: DateTime(2026, 7, 10),
        createdAt: DateTime(2026, 10, 4),
      );

      expect(t.effectiveDate, DateTime(2026, 7, 10));
    });

    test('legacy document without dates → createdAt', () {
      final t = tx(
        type: TransactionType.expense,
        amount: 10,
        createdAt: DateTime(2026, 5, 2),
      );

      expect(t.effectiveDate, DateTime(2026, 5, 2));
    });

    test('no paidDate → dueDate', () {
      final t = tx(
        type: TransactionType.expense,
        amount: 10,
        dueDate: DateTime(2026, 6, 1),
        createdAt: DateTime(2026, 5, 2),
      );

      expect(t.effectiveDate, DateTime(2026, 6, 1));
    });
  });

  group('DSH-002: totals bounded to the selected month', () {
    final imported = [
      tx(
        type: TransactionType.expense,
        amount: 100,
        categoryId: food.id,
        paidDate: DateTime(2026, 7, 15),
      ),
      tx(
        type: TransactionType.expense,
        amount: 200,
        categoryId: food.id,
        paidDate: DateTime(2026, 8, 15),
      ),
      tx(
        type: TransactionType.expense,
        amount: 300,
        categoryId: food.id,
        paidDate: DateTime(2026, 9, 15),
      ),
      tx(
        type: TransactionType.expense,
        amount: 1,
        categoryId: food.id,
        paidDate: DateTime(2026, 9, 30, 23, 59, 59),
      ),
    ];

    test('importing three months at once → none count in October', () {
      final result = summarize(imported);

      expect(result.month, october);
      expect(result.spent, 0);
      expect(result.spendingByCategory, isEmpty);
    });

    test('September shows only September (including its last second)', () {
      final result = summarize(imported, month: september);

      expect(result.spent, 301);
      expect(result.spendingByCategory, [
        CategorySpending(categoryId: food.id, amount: 301, share: 1),
      ]);
    });
  });

  group('DSH-003: Spent', () {
    test('mixed month → only paid spending and uncategorized count', () {
      final result = summarize([
        tx(
          type: TransactionType.expense,
          amount: 100,
          categoryId: food.id,
          paidDate: DateTime(2026, 10, 2),
        ),
        tx(
          type: TransactionType.expense,
          amount: 50,
          paidDate: DateTime(2026, 10, 3),
        ),
        tx(
          type: TransactionType.expense,
          amount: 1000,
          categoryId: investment.id,
          paidDate: DateTime(2026, 10, 5),
        ),
        tx(
          type: TransactionType.expense,
          amount: 2000,
          categoryId: ignored.id,
          paidDate: DateTime(2026, 10, 10),
        ),
        tx(
          type: TransactionType.expense,
          amount: 300,
          categoryId: bills.id,
          paid: false,
          dueDate: DateTime(2026, 10, 20),
        ),
      ]);

      expect(result.spent, 150);
    });
  });

  group('DSH-004: Income', () {
    test('card refund left uncategorized counts as income', () {
      final result = summarize([
        tx(
          type: TransactionType.income,
          amount: 5000,
          categoryId: salary.id,
          paidDate: DateTime(2026, 10, 5),
        ),
        tx(
          type: TransactionType.income,
          amount: 40,
          paidDate: DateTime(2026, 10, 6),
        ),
      ]);

      expect(result.income, 5040);
    });

    test('ignored income (payment received) does not count', () {
      final result = summarize([
        tx(
          type: TransactionType.income,
          amount: 2000,
          categoryId: ignored.id,
          paidDate: DateTime(2026, 10, 10),
        ),
      ]);

      expect(result.income, 0);
    });
  });

  group('DSH-005: Invested', () {
    test('monthly investment is shown and never added to Spent', () {
      final result = summarize([
        tx(
          type: TransactionType.expense,
          amount: 1000,
          categoryId: investment.id,
          paidDate: DateTime(2026, 10, 5),
        ),
        tx(
          type: TransactionType.expense,
          amount: 200,
          categoryId: food.id,
          paidDate: DateTime(2026, 10, 6),
        ),
      ]);

      expect(result.invested, 1000);
      expect(result.spent, 200);
    });
  });

  group('DSH-006: spending by category', () {
    test('Ignored does not appear; uncategorized is its own group', () {
      final result = summarize([
        tx(
          type: TransactionType.expense,
          amount: 2000,
          categoryId: ignored.id,
          paidDate: DateTime(2026, 10, 10),
        ),
        tx(
          type: TransactionType.expense,
          amount: 80,
          categoryId: food.id,
          paidDate: DateTime(2026, 10, 11),
        ),
        tx(
          type: TransactionType.expense,
          amount: 20,
          paidDate: DateTime(2026, 10, 12),
        ),
      ]);

      expect(result.spendingByCategory, [
        CategorySpending(categoryId: food.id, amount: 80, share: 0.8),
        const CategorySpending(categoryId: null, amount: 20, share: 0.2),
      ]);
    });
  });

  group('TRX-002: legacy transfers', () {
    test('a paid transfer in the month changes no total', () {
      final result = summarize([
        tx(
          type: TransactionType.transfer,
          amount: 500,
          paidDate: DateTime(2026, 10, 10),
        ),
      ]);

      expect(result.spent, 0);
      expect(result.income, 0);
      expect(result.invested, 0);
      expect(result.spendingByCategory, isEmpty);
    });
  });

  group('DSH-008: layout by month kind', () {
    test('DSH-008: month kind follows today', () {
      expect(summarize([], month: september).monthKind, MonthKind.past);
      expect(summarize([]).monthKind, MonthKind.current);
      expect(
        summarize([], month: DateTime(2026, 11)).monthKind,
        MonthKind.future,
      );
    });

    test('DSH-008: past months have no Planned and no dues', () {
      final result = summarize([
        tx(
          type: TransactionType.expense,
          amount: 10,
          categoryId: bills.id,
          paid: false,
          dueDate: DateTime(2026, 9, 20),
        ),
      ], month: september);

      expect(result.plannedPendingCount, 0);
      expect(result.upcomingDues, isEmpty);
    });
  });

  group('DSH-009: Spent vs previous month', () {
    TransactionEntity spend(double amount, DateTime date) => tx(
      type: TransactionType.expense,
      amount: amount,
      categoryId: food.id,
      paidDate: date,
    );

    test('DSH-009: same period mid-month', () {
      final result = summarize([
        spend(600, DateTime(2026, 10, 3)),
        spend(500, DateTime(2026, 9, 5)),
        spend(2500, DateTime(2026, 9, 20)),
      ]);

      expect(result.spent, 600);
      expect(result.previousSpent, 500);
      expect(result.spentChangePercent, 20);
    });

    test('DSH-009: a past month compares with the whole previous month', () {
      final result = summarize([
        spend(3000, DateTime(2026, 9, 20)),
        spend(4000, DateTime(2026, 8, 10)),
      ], month: september);

      expect(result.spentChangePercent, -25);
    });

    test('DSH-009: Mar 31 compares with all of February', () {
      final result = getDashboardSummary(
        month: DateTime(2026, 3),
        today: DateTime(2026, 3, 31),
        transactions: [
          spend(100, DateTime(2026, 3, 10)),
          spend(80, DateTime(2026, 2, 28)),
        ],
        categories: categories,
      );

      expect(result.previousSpent, 80);
    });

    test('DSH-009: nothing last month means no comparison', () {
      final result = summarize([spend(100, DateTime(2026, 10, 2))]);

      expect(result.previousSpent, isNull);
      expect(result.spentChangePercent, isNull);
    });

    test('DSH-009: investment last month is not previous Spent', () {
      final result = summarize([
        spend(100, DateTime(2026, 10, 2)),
        tx(
          type: TransactionType.expense,
          amount: 900,
          categoryId: investment.id,
          paidDate: DateTime(2026, 9, 2),
        ),
      ]);

      expect(result.previousSpent, isNull);
    });
  });

  group('DSH-010: Planned', () {
    test('DSH-010: unpaid bills in the month add to Spent', () {
      final result = summarize([
        tx(
          type: TransactionType.expense,
          amount: 1500,
          categoryId: food.id,
          paidDate: DateTime(2026, 10, 2),
        ),
        tx(
          type: TransactionType.expense,
          amount: 180,
          categoryId: bills.id,
          paid: false,
          dueDate: DateTime(2026, 10, 20),
        ),
        tx(
          type: TransactionType.expense,
          amount: 100,
          categoryId: bills.id,
          paid: false,
          dueDate: DateTime(2026, 10, 3),
        ),
        // Earlier month: not part of October.
        tx(
          type: TransactionType.expense,
          amount: 2000,
          categoryId: bills.id,
          paid: false,
          dueDate: DateTime(2026, 9, 28),
        ),
        // Unpaid investment: never Planned.
        tx(
          type: TransactionType.expense,
          amount: 1000,
          categoryId: investment.id,
          paid: false,
          dueDate: DateTime(2026, 10, 15),
        ),
      ]);

      expect(result.plannedPendingAmount, 280);
      expect(result.plannedPendingCount, 2);
      expect(result.planned, 1780);
    });

    test('DSH-010: nothing pending leaves Planned equal to Spent', () {
      final result = summarize([
        tx(
          type: TransactionType.expense,
          amount: 900,
          categoryId: food.id,
          paidDate: DateTime(2026, 10, 2),
        ),
      ]);

      expect(result.plannedPendingCount, 0);
      expect(result.planned, 900);
    });

    test('DSH-011: a monthly template next month is estimated', () {
      final rent = tx(
        type: TransactionType.expense,
        amount: 2000,
        categoryId: bills.id,
        paid: false,
        dueDate: DateTime(2026, 8, 10),
      ).copyWith(isRecurring: true, frequency: TransactionFrequency.monthly);

      final result = summarize([rent], month: DateTime(2026, 11));

      expect(result.monthKind, MonthKind.future);
      expect(result.plannedPendingAmount, 2000);
      expect(result.plannedPendingCount, 1);
      expect(result.spent, 0);
    });

    test('DSH-010: an unpaid monthly template counts as a bill (0004)', () {
      final gym = tx(
        type: TransactionType.expense,
        amount: 100,
        categoryId: bills.id,
        paid: false,
        dueDate: DateTime(2026, 10, 15),
      ).copyWith(isRecurring: true, frequency: TransactionFrequency.monthly);

      final result = summarize([gym]);

      expect(result.plannedPendingCount, 1);
      expect(result.plannedPendingAmount, 100);
    });

    test('DSH-010: a legacy weekly template is not a bill (0004)', () {
      final weekly = tx(
        type: TransactionType.expense,
        amount: 100,
        categoryId: bills.id,
        paid: false,
        dueDate: DateTime(2026, 10, 15),
      ).copyWith(isRecurring: true, frequency: TransactionFrequency.weekly);

      final result = summarize([weekly]);

      expect(result.plannedPendingCount, 0);
    });

    test('DSH-011: a paid template is not projected twice into its month', () {
      final rent = tx(
        type: TransactionType.expense,
        amount: 2000,
        categoryId: bills.id,
        paidDate: DateTime(2026, 10, 3),
      ).copyWith(isRecurring: true, frequency: TransactionFrequency.monthly);

      final result = summarize([rent]);

      expect(result.plannedPendingCount, 0);
    });
  });

  group('DSH-012: uncategorized warning', () {
    test('DSH-012: counts paid spending without a category', () {
      final result = summarize([
        for (var i = 0; i < 8; i++)
          tx(
            type: TransactionType.expense,
            amount: 10,
            paidDate: DateTime(2026, 9, 1 + i),
          ),
        tx(
          type: TransactionType.expense,
          amount: 10,
          categoryId: 'deleted',
          paidDate: DateTime(2026, 9, 12),
        ),
        tx(
          type: TransactionType.expense,
          amount: 10,
          categoryId: food.id,
          paidDate: DateTime(2026, 9, 13),
        ),
        tx(
          type: TransactionType.income,
          amount: 10,
          paidDate: DateTime(2026, 9, 14),
        ),
      ], month: september);

      expect(result.uncategorizedCount, 9);
    });

    test('DSH-012: none when everything is categorized', () {
      final result = summarize([
        tx(
          type: TransactionType.expense,
          amount: 10,
          categoryId: food.id,
          paidDate: DateTime(2026, 10, 2),
        ),
      ]);

      expect(result.uncategorizedCount, 0);
    });
  });

  group('DSH-013: spending by category list', () {
    test('DSH-013: every group, highest first, with its share', () {
      final twelve = [
        for (var i = 0; i < 12; i++) category('cat-$i', CategoryKind.spending),
      ];
      final result = getDashboardSummary(
        month: october,
        today: today,
        categories: twelve,
        transactions: [
          for (var i = 0; i < 12; i++)
            tx(
              type: TransactionType.expense,
              amount: 10.0 + i,
              categoryId: 'cat-$i',
              paidDate: DateTime(2026, 10, 2),
            ),
        ],
      );

      expect(result.spendingByCategory, hasLength(12));
      expect(result.spendingByCategory.first.categoryId, 'cat-11');
      expect(result.spendingByCategory.map((e) => e.amount).toList(), [
        for (var i = 11; i >= 0; i--) 10.0 + i,
      ]);
    });

    test('DSH-013: Food R\$ 500 of R\$ 2,000 is 25%', () {
      final result = summarize([
        tx(
          type: TransactionType.expense,
          amount: 500,
          categoryId: food.id,
          paidDate: DateTime(2026, 10, 2),
        ),
        tx(
          type: TransactionType.expense,
          amount: 1500,
          categoryId: bills.id,
          paidDate: DateTime(2026, 10, 3),
        ),
      ]);

      final foodRow = result.spendingByCategory.last;
      expect(foodRow.categoryId, food.id);
      expect(foodRow.share, 0.25);
    });
  });

  group('DSH-015: upcoming dues', () {
    TransactionEntity bill(String id, DateTime due) => tx(
      type: TransactionType.expense,
      amount: 10,
      categoryId: bills.id,
      paid: false,
      dueDate: due,
    ).copyWith(id: id);

    test('DSH-015: overdue and next 10 days, soonest first', () {
      final internet = bill('internet', DateTime(2026, 10, 3));
      final electricity = bill('electricity', DateTime(2026, 10, 12));
      final gym = bill('gym', DateTime(2026, 10, 25));

      final result = summarize([gym, electricity, internet]);

      expect(result.upcomingDues, [internet, electricity]);
    });

    test('DSH-015: today + 10 days is the last day included', () {
      final edge = bill('edge', DateTime(2026, 10, 16));
      final beyond = bill('beyond', DateTime(2026, 10, 17));

      expect(summarize([beyond, edge]).upcomingDues, [edge]);
    });

    test('DSH-015: at most 5, projected bills included', () {
      final rent =
          tx(
            type: TransactionType.expense,
            amount: 2000,
            categoryId: bills.id,
            paid: false,
            dueDate: DateTime(2026, 8, 10),
          ).copyWith(
            paid: true,
            paidDate: DateTime(2026, 8, 10),
            isRecurring: true,
            frequency: TransactionFrequency.monthly,
          );
      final real = [
        for (var i = 0; i < 5; i++) bill('b$i', DateTime(2026, 10, 7 + i)),
      ];

      final result = summarize([rent, ...real]);

      expect(result.upcomingDues, hasLength(5));
      // The projected October rent (due Oct 10) sits among the earliest.
      expect(
        result.upcomingDues.any(
          (tx) => tx.id == 'projected:${rent.id}:2026-10',
        ),
        isTrue,
      );
    });

    test('DSH-015: paid, investment, and other months show no dues', () {
      final paid = bill('paid', DateTime(2026, 10, 8)).copyWith(paid: true);
      final invest = tx(
        type: TransactionType.expense,
        amount: 10,
        categoryId: investment.id,
        paid: false,
        dueDate: DateTime(2026, 10, 8),
      );

      expect(summarize([paid, invest]).upcomingDues, isEmpty);
      expect(
        summarize([
          bill('x', DateTime(2026, 10, 8)),
        ], month: september).upcomingDues,
        isEmpty,
      );
    });

    test('DSH-015: a window crossing into November uses the projection', () {
      final rent =
          tx(
            type: TransactionType.expense,
            amount: 2000,
            categoryId: bills.id,
            paid: false,
            dueDate: DateTime(2026, 8, 2),
          ).copyWith(
            paid: true,
            paidDate: DateTime(2026, 8, 2),
            isRecurring: true,
            frequency: TransactionFrequency.monthly,
          );
      final instance = tx(
        type: TransactionType.expense,
        amount: 2000,
        categoryId: bills.id,
        paid: false,
        dueDate: DateTime(2026, 10, 2),
      ).copyWith(parentRecurringId: rent.id);

      final result = getDashboardSummary(
        month: october,
        today: DateTime(2026, 10, 28),
        transactions: [rent, instance],
        categories: categories,
      );

      expect(result.upcomingDues.map((t) => t.id), [
        instance.id,
        'projected:${rent.id}:2026-11',
      ]);
    });
  });

  group('DSH-016: nothing else on Home', () {
    test('DSH-016: totals cover every account', () {
      final result = summarize([
        tx(
          type: TransactionType.expense,
          amount: 10,
          categoryId: food.id,
          paidDate: DateTime(2026, 10, 2),
        ).copyWith(accountFrom: 'a'),
        tx(
          type: TransactionType.expense,
          amount: 20,
          categoryId: food.id,
          paidDate: DateTime(2026, 10, 3),
        ).copyWith(accountFrom: 'b'),
      ]);

      expect(result.spent, 30);
    });
  });
}
