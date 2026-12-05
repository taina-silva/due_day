import 'package:due_day/core/utils/extensions/month_extension.dart';
import 'package:due_day/core/utils/text_folding.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/domain/entities/system_categories.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_filter.dart';

/// Applies the History filters and search in memory (TRX-005…TRX-007).
///
/// Everything uses the effective date (TRX-003), the filters combine with
/// AND, and the result is newest first.
class FilterTransactions {
  List<TransactionEntity> call({
    required List<TransactionEntity> transactions,
    required List<CategoryEntity> categories,
    required TransactionFilter filter,
  }) {
    final range = filter.month?.monthRange;
    final categoryById = {for (final c in categories) c.id: c};
    final query = foldAccents(filter.query.trim());

    bool isUncategorized(TransactionEntity tx) {
      final id = tx.category;
      if (id == null) return true;
      return !categoryById.containsKey(id) && !SystemCategories.isSystemId(id);
    }

    bool matchesQuery(TransactionEntity tx) {
      if (query.isEmpty) return true;
      final text =
          tx.displayName(categoryName: categoryById[tx.category]?.name) ?? '';
      return foldAccents(text).contains(query);
    }

    final result = transactions.where((tx) {
      if (range != null && !range.contains(tx.effectiveDate)) return false;
      if (filter.type != null && tx.type != filter.type) return false;
      if (filter.categoryId != null && tx.category != filter.categoryId) {
        return false;
      }
      if (filter.uncategorizedOnly && !isUncategorized(tx)) return false;
      final accountId = filter.accountId;
      if (accountId != null &&
          tx.accountFrom != accountId &&
          tx.accountTo != accountId) {
        return false;
      }
      return matchesQuery(tx);
    }).toList()..sort((a, b) => b.effectiveDate.compareTo(a.effectiveDate));

    return result;
  }
}
