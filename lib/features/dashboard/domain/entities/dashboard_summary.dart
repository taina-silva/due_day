import 'package:due_day/core/utils/extensions/month_extension.dart';
import 'package:due_day/features/dashboard/domain/utils/percent_change.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:equatable/equatable.dart';

/// Spending of one category (or of the Uncategorized group) in a month
/// (DSH-013).
class CategorySpending extends Equatable {
  /// Null for the Uncategorized group.
  final String? categoryId;
  final double amount;

  /// Share of Spent, 0…1.
  final double share;

  const CategorySpending({
    required this.categoryId,
    required this.amount,
    required this.share,
  });

  @override
  List<Object?> get props => [categoryId, amount, share];
}

class DashboardSummary extends Equatable {
  /// First day of the month the totals belong to (DSH-001).
  final DateTime month;
  final MonthKind monthKind;

  /// Paid expenses in `spending` (or no) categories (DSH-003).
  final double spent;

  /// What counted as Spent in the comparison period (DSH-009); null when
  /// there is nothing to compare with.
  final double? previousSpent;

  /// Paid income not in `ignored` categories (DSH-004).
  final double income;

  /// Paid expenses in `investment` categories (DSH-005).
  final double invested;

  /// Sum and count of unpaid bills (real and projected) due in the month
  /// (DSH-010).
  final double plannedPendingAmount;
  final int plannedPendingCount;

  /// Number of paid spending expenses without a category (DSH-012).
  final int uncategorizedCount;

  /// Every group, highest amount first (DSH-013).
  final List<CategorySpending> spendingByCategory;

  /// Overdue bills and bills due in the next 10 days (DSH-015).
  final List<TransactionEntity> upcomingDues;

  const DashboardSummary({
    required this.month,
    required this.monthKind,
    required this.spent,
    required this.income,
    required this.invested,
    required this.plannedPendingAmount,
    required this.plannedPendingCount,
    required this.uncategorizedCount,
    required this.spendingByCategory,
    required this.upcomingDues,
    this.previousSpent,
  });

  /// Rounded change of Spent vs the previous period (DSH-009); null when
  /// there is no comparison.
  int? get spentChangePercent => percentChange(spent, previousSpent);

  /// Spent plus what is still to pay in the month (DSH-010).
  double get planned => spent + plannedPendingAmount;

  @override
  List<Object?> get props => [
    month,
    monthKind,
    spent,
    previousSpent,
    income,
    invested,
    plannedPendingAmount,
    plannedPendingCount,
    uncategorizedCount,
    spendingByCategory,
    upcomingDues,
  ];
}
