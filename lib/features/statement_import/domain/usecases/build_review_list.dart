import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/domain/entities/category_kind.dart';
import 'package:due_day/features/categories/domain/entities/category_rule_entity.dart';
import 'package:due_day/features/categories/domain/entities/system_categories.dart';
import 'package:due_day/features/categories/domain/repositories/category_repository.dart';
import 'package:due_day/features/categories/domain/repositories/category_rule_repository.dart';
import 'package:due_day/features/statement_import/domain/entities/import_review_item.dart';
import 'package:due_day/features/statement_import/domain/entities/parsed_statement_transaction.dart';
import 'package:due_day/features/statement_import/domain/repositories/statement_import_repository.dart';
import 'package:due_day/features/statement_import/domain/utils/find_match_candidates.dart';
import 'package:due_day/features/statement_import/domain/utils/normalize_memo_key.dart';
import 'package:due_day/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:fpdart/fpdart.dart';

class BuildReviewList {
  final StatementImportRepository repository;
  final CategoryRuleRepository categoryRuleRepository;
  final CategoryRepository categoryRepository;
  final TransactionRepository transactionRepository;
  final FindMatchCandidates findMatchCandidates;

  BuildReviewList({
    required this.repository,
    required this.categoryRuleRepository,
    required this.categoryRepository,
    required this.transactionRepository,
    this.findMatchCandidates = const FindMatchCandidates(),
  });

  Future<Either<Failure, List<ImportReviewItem>>> call(
    List<ParsedStatementTransaction> parsed,
  ) async {
    final ids = parsed.map((p) => p.externalId).toSet();

    final existingResult = await repository.findExistingExternalIds(ids);
    final rulesResult = await categoryRuleRepository.getRules();
    final categoriesResult = await categoryRepository.getCategories().first;
    final scheduledResult = await transactionRepository.getUnpaidExpenses();

    final failure =
        _failureOf(existingResult) ??
        _failureOf(rulesResult) ??
        _failureOf(categoriesResult) ??
        _failureOf(scheduledResult);
    if (failure != null) return Left(failure);

    final existingIds = existingResult.getOrElse((_) => <String>{});
    final rulesByKey = {
      for (final rule in rulesResult.getOrElse((_) => const [])) rule.key: rule,
    };
    final categoriesById = {
      for (final category in categoriesResult.getOrElse((_) => const []))
        category.id: category,
    };

    final items = <ImportReviewItem>[];
    final matchable = <int, ParsedStatementTransaction>{};
    for (var i = 0; i < parsed.length; i++) {
      final p = parsed[i];
      final isDuplicate = existingIds.contains(p.externalId);
      final isExpense = p.amount < 0;
      final ruleKey = normalizeMemoKey(p.memo, isExpense: isExpense);

      final category = _categoryFor(
        p,
        isDuplicate: isDuplicate,
        rule: ruleKey == null ? null : rulesByKey[ruleKey],
        categoriesById: categoriesById,
      );

      items.add(
        ImportReviewItem(
          parsed: p,
          status: isDuplicate
              ? ImportReviewStatus.alreadyImported
              : ImportReviewStatus.pendingNew,
          selectedForImport: !isDuplicate,
          ruleKey: ruleKey,
          categoryId: category.categoryId,
          categoryName: category.categoryName,
        ),
      );
      if (!isDuplicate && isExpense) matchable[i] = p;
    }

    if (matchable.isEmpty) return Right(items);

    final candidates = findMatchCandidates(
      lines: matchable,
      scheduled: scheduledResult.getOrElse((_) => const []),
    );
    for (final entry in candidates.entries) {
      if (entry.value.isEmpty) continue;
      final item = items[entry.key];
      final first = entry.value.first;
      final category = _existingCategory(first.category, categoriesById);
      items[entry.key] = item.copyWith(
        matchCandidates: entry.value,
        matchedTransactionId: first.id,
        // The scheduled bill keeps its own category (IMP-015).
        categoryId: category?.id,
        categoryName: category?.name,
      );
    }
    return Right(items);
  }

  /// Learned rule first (IMP-011), then the built-in *Ignored* suggestion
  /// (IMP-008). Already imported items are never categorized.
  ({String? categoryId, String? categoryName}) _categoryFor(
    ParsedStatementTransaction p, {
    required bool isDuplicate,
    required CategoryRuleEntity? rule,
    required Map<String, CategoryEntity> categoriesById,
  }) {
    if (isDuplicate) return (categoryId: null, categoryName: null);

    final fromRule = rule == null
        ? null
        : _existingCategory(rule.categoryId, categoriesById);
    if (fromRule != null) {
      return (categoryId: fromRule.id, categoryName: fromRule.name);
    }
    if (p.suggestedCategoryKind == CategoryKind.ignored) {
      return (categoryId: SystemCategories.ignoredId, categoryName: null);
    }
    return (categoryId: null, categoryName: null);
  }

  /// A category that still exists; a rule pointing to a deleted category is
  /// ignored (IMP-011).
  CategoryEntity? _existingCategory(
    String? id,
    Map<String, CategoryEntity> categoriesById,
  ) {
    if (id == null || id.isEmpty) return null;
    return categoriesById[id];
  }

  Failure? _failureOf<T>(Either<Failure, T> result) =>
      result.fold((failure) => failure, (_) => null);
}
