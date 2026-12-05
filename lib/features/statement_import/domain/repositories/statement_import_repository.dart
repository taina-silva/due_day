import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/categories/domain/entities/category_rule_entity.dart';
import 'package:due_day/features/statement_import/domain/entities/matched_transaction_update.dart';
import 'package:due_day/features/statement_import/domain/entities/parsed_statement_transaction.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fpdart/fpdart.dart';

abstract class StatementImportRepository {
  /// Pure parsing, no I/O beyond the given content. Detects the format from
  /// the content, never the file name (IMP-003), and delegates to the
  /// matching parser. Unsupported content → `UnsupportedFileFormatFailure`.
  Either<Failure, List<ParsedStatementTransaction>> parseStatement({
    required String content,
  });

  /// Returns which of [externalIds] already exist among the user's
  /// transactions (i.e. were imported before).
  Future<Either<Failure, Set<String>>> findExistingExternalIds(
    Set<String> externalIds,
  );

  /// Persists the whole import in one batch (chunked under Firestore's
  /// write cap): [toCreate] new transactions, [toMarkPaid] scheduled
  /// transactions paid by a line, and the learned [rules]. Also keeps
  /// category counters in sync. Never writes accounts (IMP-010).
  Future<Either<Failure, void>> confirmImport({
    required List<TransactionEntity> toCreate,
    required List<MatchedTransactionUpdate> toMarkPaid,
    required List<CategoryRuleEntity> rules,
  });
}
