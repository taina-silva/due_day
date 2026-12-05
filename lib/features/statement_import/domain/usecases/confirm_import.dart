import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/categories/domain/entities/category_rule_entity.dart';
import 'package:due_day/features/statement_import/domain/entities/import_review_item.dart';
import 'package:due_day/features/statement_import/domain/entities/import_summary.dart';
import 'package:due_day/features/statement_import/domain/entities/matched_transaction_update.dart';
import 'package:due_day/features/statement_import/domain/repositories/statement_import_repository.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

class ConfirmImport {
  final StatementImportRepository repository;

  ConfirmImport(this.repository);

  Future<Either<Failure, ImportSummary>> call({
    required List<ImportReviewItem> reviewItems,
    required String userId,
    required String destinationAccountId,
  }) async {
    final skippedDuplicates = reviewItems
        .where((item) => item.status == ImportReviewStatus.alreadyImported)
        .length;

    final accepted = reviewItems
        .where((item) => item.selectedForImport && item.isNew)
        .toList();

    final skippedByUser =
        reviewItems.length - accepted.length - skippedDuplicates;

    final now = DateTime.now();
    final toCreate = <TransactionEntity>[];
    final toMarkPaid = <MatchedTransactionUpdate>[];
    final rules = <String, CategoryRuleEntity>{};

    for (final item in accepted) {
      final matched = item.matchedTransaction;
      if (matched != null) {
        toMarkPaid.add(
          _markPaid(item, matched, destinationAccountId: destinationAccountId),
        );
      } else {
        toCreate.add(
          _newTransaction(
            item,
            userId: userId,
            destinationAccountId: destinationAccountId,
            createdAt: now,
          ),
        );
      }

      // Categorized items teach a rule; uncategorized ones leave rules
      // alone (IMP-012). A repeated key keeps the last choice.
      final key = item.ruleKey;
      final categoryId = item.categoryId;
      if (key != null && categoryId != null) {
        rules[key] = CategoryRuleEntity(
          key: key,
          categoryId: categoryId,
          updatedAt: now,
        );
      }
    }

    // The account is stored on each transaction; no account changes
    // (IMP-010).
    final result = await repository.confirmImport(
      toCreate: toCreate,
      toMarkPaid: toMarkPaid,
      rules: rules.values.toList(),
    );

    return result.map(
      (_) => ImportSummary(
        importedCount: toCreate.length,
        matchedCount: toMarkPaid.length,
        skippedDuplicateCount: skippedDuplicates,
        skippedByUserCount: skippedByUser,
      ),
    );
  }

  TransactionEntity _newTransaction(
    ImportReviewItem item, {
    required String userId,
    required String destinationAccountId,
    required DateTime createdAt,
  }) {
    final parsed = item.parsed;
    final isExpense = parsed.amount < 0;

    return TransactionEntity(
      id: const Uuid().v4(),
      userId: userId,
      type: isExpense ? TransactionType.expense : TransactionType.income,
      amount: parsed.amount.abs(),
      category: item.categoryId,
      accountFrom: isExpense ? destinationAccountId : null,
      accountTo: isExpense ? null : destinationAccountId,
      dueDate: parsed.date,
      paidDate: parsed.date,
      paid: true,
      isRecurring: false,
      frequency: TransactionFrequency.none,
      description: parsed.memo,
      createdAt: createdAt,
      externalId: parsed.externalId,
      importSource: parsed.source.name,
    );
  }

  /// A matched line pays the scheduled transaction: statement date, amount
  /// and account; the scheduled category is kept unless the item's category
  /// was changed (IMP-015).
  MatchedTransactionUpdate _markPaid(
    ImportReviewItem item,
    TransactionEntity scheduled, {
    required String destinationAccountId,
  }) {
    final parsed = item.parsed;
    return MatchedTransactionUpdate(
      previousCategoryId: scheduled.category,
      transaction: scheduled.copyWith(
        paid: true,
        paidDate: parsed.date,
        amount: parsed.amount.abs(),
        accountFrom: destinationAccountId,
        category: item.categoryId ?? scheduled.category,
        externalId: parsed.externalId,
        importSource: parsed.source.name,
      ),
    );
  }
}
