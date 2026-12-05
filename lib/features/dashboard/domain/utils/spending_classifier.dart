import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/domain/entities/category_kind.dart';
import 'package:due_day/features/categories/domain/entities/system_categories.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';

/// Key of the "Uncategorized" group in per-category totals (DSH-006).
const String uncategorizedKey = '';

/// Decides how a transaction counts in the dashboard (DSH-003…DSH-006).
class SpendingClassifier {
  final Map<String, CategoryKind> _kindById;

  SpendingClassifier(List<CategoryEntity> categories)
    : _kindById = {for (final c in categories) c.id: c.kind};

  /// The category kind of [tx], or null when it has no category or the
  /// category no longer exists. System ids keep their kind even when their
  /// document is missing.
  CategoryKind? kindOf(TransactionEntity tx) {
    final id = tx.category;
    if (id == null) return null;
    return _kindById[id] ?? SystemCategories.kindFor(id);
  }

  bool isUncategorized(TransactionEntity tx) => kindOf(tx) == null;

  /// Whether [tx] is an expense that can count as spending, paid or not: a
  /// `spending` category, or no (or a deleted) category (DSH-003).
  bool isSpendingExpense(TransactionEntity tx) {
    if (tx.type != TransactionType.expense) return false;
    return (kindOf(tx) ?? CategoryKind.spending) == CategoryKind.spending;
  }

  /// The group a paid expense counts under, or null when it is not spending.
  /// Uncategorized expenses use [uncategorizedKey].
  String? spendingGroupOf(TransactionEntity tx) {
    if (!tx.paid || !isSpendingExpense(tx)) return null;
    return isUncategorized(tx) ? uncategorizedKey : tx.category;
  }

  /// An unpaid expense that counts as a bill in Planned and upcoming dues
  /// (DSH-010). A monthly/yearly template is its series' first occurrence,
  /// so it counts; a legacy weekly/bi-weekly template doesn't.
  bool isUnpaidBill(TransactionEntity tx) =>
      !tx.paid && !tx.isLegacyTemplate && isSpendingExpense(tx);
}
