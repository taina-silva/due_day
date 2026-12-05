import 'package:due_day/core/utils/extensions/month_extension.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/domain/entities/category_kind.dart';
import 'package:due_day/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:due_day/features/dashboard/domain/usecases/project_recurring_occurrences.dart';
import 'package:due_day/features/dashboard/domain/utils/spending_classifier.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';

/// Computes one calendar month of Home (DSH-001…DSH-016).
///
/// Only transactions whose effective date (TRX-003) falls inside the month
/// count. Legacy transfers count nowhere (TRX-002). Balances don't exist
/// (DSH-007).
class GetDashboardSummary {
  /// How far ahead the upcoming dues look (DSH-015).
  static const int dueWindowDays = 10;
  static const int maxUpcomingDues = 5;

  final ProjectRecurringOccurrences projectRecurringOccurrences;

  GetDashboardSummary({ProjectRecurringOccurrences? projectOccurrences})
    : projectRecurringOccurrences =
          projectOccurrences ?? ProjectRecurringOccurrences();

  DashboardSummary call({
    required DateTime month,
    required DateTime today,
    required List<TransactionEntity> transactions,
    required List<CategoryEntity> categories,
  }) {
    final selected = month.monthStart;
    final range = selected.monthRange;
    final kind = selected.monthKindAt(today);
    final classifier = SpendingClassifier(categories);
    final previousRange = selected.previousPeriod(today);

    double spent = 0;
    double previousSpent = 0;
    double income = 0;
    double invested = 0;
    var uncategorizedCount = 0;
    final byGroup = <String, double>{};

    for (final tx in transactions) {
      if (!tx.paid || tx.type == TransactionType.transfer) continue;
      final date = tx.effectiveDate;

      if (previousRange.contains(date)) {
        if (classifier.spendingGroupOf(tx) != null) previousSpent += tx.amount;
      }
      if (!range.contains(date)) continue;

      final txKind = classifier.kindOf(tx);

      if (tx.type == TransactionType.income) {
        if (txKind != CategoryKind.ignored) income += tx.amount;
        continue;
      }

      switch (txKind ?? CategoryKind.spending) {
        case CategoryKind.spending:
          spent += tx.amount;
          final group = classifier.spendingGroupOf(tx)!;
          byGroup[group] = (byGroup[group] ?? 0) + tx.amount;
          if (group == uncategorizedKey) uncategorizedCount++;
        case CategoryKind.investment:
          invested += tx.amount;
        case CategoryKind.ignored:
          break;
      }
    }

    final spendingByCategory =
        byGroup.entries
            .map(
              (e) => CategorySpending(
                categoryId: e.key == uncategorizedKey ? null : e.key,
                amount: e.value,
                share: spent > 0 ? e.value / spent : 0,
              ),
            )
            .toList()
          ..sort((a, b) => b.amount.compareTo(a.amount));

    // Unpaid bills: stored ones plus estimates of recurring bills that have
    // no instance yet (DSH-011). Only current and future months plan.
    final bills = <TransactionEntity>[];
    if (kind != MonthKind.past) {
      bills
        ..addAll(
          transactions.where(
            (tx) =>
                classifier.isUnpaidBill(tx) &&
                tx.dueDate != null &&
                range.contains(tx.dueDate!),
          ),
        )
        ..addAll(
          projectRecurringOccurrences(
            month: selected,
            transactions: transactions,
            categories: categories,
          ),
        );
    }

    return DashboardSummary(
      month: selected,
      monthKind: kind,
      spent: spent,
      previousSpent: previousSpent > 0 ? previousSpent : null,
      income: income,
      invested: invested,
      plannedPendingAmount: bills.fold(0.0, (sum, tx) => sum + tx.amount),
      plannedPendingCount: bills.length,
      uncategorizedCount: kind == MonthKind.future ? 0 : uncategorizedCount,
      spendingByCategory: spendingByCategory,
      upcomingDues: kind == MonthKind.current
          ? _upcomingDues(transactions, categories, classifier, today)
          : const [],
    );
  }

  /// Overdue bills (any earlier date) and bills due from today through
  /// today + 10 days, soonest first (DSH-015).
  List<TransactionEntity> _upcomingDues(
    List<TransactionEntity> transactions,
    List<CategoryEntity> categories,
    SpendingClassifier classifier,
    DateTime today,
  ) {
    final day = today.dayOnly;
    final limit = DateTime(day.year, day.month, day.day + dueWindowDays + 1);

    final candidates = <TransactionEntity>[
      ...transactions.where(
        (tx) => classifier.isUnpaidBill(tx) && tx.dueDate != null,
      ),
      // The window can cross into next month.
      ...projectRecurringOccurrences(
        month: day.monthStart,
        transactions: transactions,
        categories: categories,
      ),
      ...projectRecurringOccurrences(
        month: day.nextMonthStart,
        transactions: transactions,
        categories: categories,
      ),
    ];

    final dues =
        candidates.where((tx) => tx.dueDate!.dayOnly.isBefore(limit)).toList()
          ..sort((a, b) => a.dueDate!.compareTo(b.dueDate!));

    return dues.take(maxUpcomingDues).toList();
  }
}
