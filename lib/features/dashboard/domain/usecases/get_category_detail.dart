import 'package:due_day/core/utils/extensions/month_extension.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/dashboard/domain/entities/category_detail.dart';
import 'package:due_day/features/dashboard/domain/utils/spending_classifier.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';

/// Spending of one category in a month (DSH-014).
///
/// [categoryId] null is the Uncategorized group (no category, or a category
/// that no longer exists).
class GetCategoryDetail {
  CategoryDetail call({
    required DateTime month,
    required DateTime today,
    required String? categoryId,
    required List<TransactionEntity> transactions,
    required List<CategoryEntity> categories,
  }) {
    final selected = month.monthStart;
    final range = selected.monthRange;
    final previousRange = selected.previousPeriod(today);
    final classifier = SpendingClassifier(categories);
    final wantedGroup = categoryId ?? uncategorizedKey;

    final counted = <TransactionEntity>[];
    double previousTotal = 0;

    for (final tx in transactions) {
      if (classifier.spendingGroupOf(tx) != wantedGroup) continue;
      final date = tx.effectiveDate;
      if (range.contains(date)) counted.add(tx);
      if (previousRange.contains(date)) previousTotal += tx.amount;
    }

    counted.sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));

    return CategoryDetail(
      month: selected,
      categoryId: categoryId,
      total: counted.fold(0.0, (sum, tx) => sum + tx.amount),
      previousTotal: previousTotal > 0 ? previousTotal : null,
      transactions: counted,
    );
  }
}
