import 'package:due_day/features/categories/domain/entities/system_categories.dart';
import 'package:due_day/features/categories/domain/repositories/category_repository.dart';
import 'package:due_day/features/categories/domain/repositories/category_rule_repository.dart';
import 'package:due_day/features/statement_import/domain/utils/normalize_memo_key.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';

/// Suggests a category for a manually typed description from the learned
/// rules (TRX-009, CAT-006). Read-only: the manual form never creates or
/// changes rules.
class SuggestCategory {
  final CategoryRuleRepository ruleRepository;
  final CategoryRepository categoryRepository;

  SuggestCategory({
    required this.ruleRepository,
    required this.categoryRepository,
  });

  /// The id of the suggested category, or null when the description has no
  /// rule, the rules can't be read, or the rule points to a category that no
  /// longer exists.
  Future<String?> call({
    required String description,
    required TransactionType type,
  }) async {
    final key = normalizeMemoKey(
      description,
      isExpense: type == TransactionType.expense,
    );
    if (key == null) return null;

    final rules = (await ruleRepository.getRules()).getOrElse((_) => const []);
    final categoryId = rules
        .where((rule) => rule.key == key)
        .map((rule) => rule.categoryId)
        .firstOrNull;
    if (categoryId == null) return null;
    if (SystemCategories.isSystemId(categoryId)) return categoryId;

    final categories = (await categoryRepository.getCategories().first)
        .getOrElse((_) => const []);
    return categories.any((category) => category.id == categoryId)
        ? categoryId
        : null;
  }
}
