import 'package:due_day/core/utils/extensions/month_extension.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/dashboard/domain/utils/spending_classifier.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';

/// Id prefix of projected occurrences (DSH-011).
const String projectedIdPrefix = 'projected:';

extension ProjectedTransaction on TransactionEntity {
  /// Whether this is an estimate computed on the fly, not a stored document.
  bool get isProjected => id.startsWith(projectedIdPrefix);
}

/// Estimates the recurring bills of a month that have no stored instance yet
/// (DSH-011). Nothing is saved: the real transaction replaces the estimate as
/// soon as it exists.
class ProjectRecurringOccurrences {
  /// Projected unpaid occurrences due in [month].
  ///
  /// Only monthly and yearly expense templates of kind `spending` (or
  /// uncategorized) are projected.
  List<TransactionEntity> call({
    required DateTime month,
    required List<TransactionEntity> transactions,
    required List<CategoryEntity> categories,
  }) {
    final classifier = SpendingClassifier(categories);
    final target = month.monthStart;
    final projected = <TransactionEntity>[];

    for (final template in transactions) {
      if (!template.isRecurring || template.parentRecurringId != null) continue;
      if (!classifier.isSpendingExpense(template)) continue;

      final start = template.dueDate ?? template.createdAt;
      if (!_occursIn(template.frequency, start, target)) continue;

      final hasInstance = transactions.any(
        (tx) =>
            tx.parentRecurringId == template.id &&
            tx.dueDate != null &&
            tx.dueDate!.monthStart == target,
      );
      if (hasInstance) continue;

      projected.add(
        TransactionEntity(
          id:
              '$projectedIdPrefix${template.id}:'
              '${target.year}-${target.month.toString().padLeft(2, '0')}',
          userId: template.userId,
          type: TransactionType.expense,
          amount: template.amount,
          paid: false,
          isRecurring: false,
          category: template.category,
          accountFrom: template.accountFrom,
          dueDate: target.withDayClamped(start.day),
          description: template.description,
          notes: template.notes,
          parentRecurringId: template.id,
          createdAt: target,
        ),
      );
    }
    return projected;
  }

  bool _occursIn(
    TransactionFrequency frequency,
    DateTime start,
    DateTime month,
  ) {
    final startMonth = start.monthStart;
    switch (frequency) {
      case TransactionFrequency.monthly:
        return month.isAfter(startMonth);
      case TransactionFrequency.yearly:
        return month.month == start.month && month.year > start.year;
      case TransactionFrequency.none:
      case TransactionFrequency.weekly:
      case TransactionFrequency.biWeekly:
        return false;
    }
  }
}
