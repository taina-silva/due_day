import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:fpdart/fpdart.dart';

abstract class TransactionRepository {
  Future<Either<Failure, TransactionEntity>> addTransaction(
    TransactionEntity transaction,
  );
  Future<Either<Failure, TransactionEntity>> updateTransaction(
    TransactionEntity transaction,
  );
  Future<Either<Failure, void>> deleteTransaction(String transactionId);
  Future<Either<Failure, TransactionEntity>> getTransaction(
    String transactionId,
  );

  // Method with optional filters
  Stream<Either<Failure, List<TransactionEntity>>> getTransactions({
    DateTime? startDate,
    DateTime? endDate,
    String? categoryId,
    TransactionType? type,
    TransactionFrequency? frequency,
  });

  Future<Either<Failure, List<TransactionEntity>>> addTransactionsBatch(
    List<TransactionEntity> transactions,
  );

  Future<Either<Failure, Set<String>>> findExistingExternalIds(
    Set<String> externalIds,
  );

  /// Unpaid expenses, used to match imported lines to scheduled bills
  /// (IMP-014). Recurring templates are included; callers filter them.
  Future<Either<Failure, List<TransactionEntity>>> getUnpaidExpenses();
}
