import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/repositories/transaction_repository.dart';
import 'package:due_day/features/transactions/domain/usecases/plan_recurring_occurrences.dart';
import 'package:fpdart/fpdart.dart';

/// Creates the missing occurrences of every monthly and yearly template
/// (TRX-014). Occurrences are always unpaid and never touch accounts.
class SyncRecurringTransactions {
  final TransactionRepository transactionRepository;
  final PlanRecurringOccurrences planOccurrences;

  SyncRecurringTransactions({
    required this.transactionRepository,
    PlanRecurringOccurrences? planOccurrences,
  }) : planOccurrences = planOccurrences ?? PlanRecurringOccurrences();

  /// Returns the occurrences that were created.
  Future<Either<Failure, List<TransactionEntity>>> call({DateTime? now}) async {
    final loaded = await transactionRepository.getTransactions().first;
    return loaded.fold<Future<Either<Failure, List<TransactionEntity>>>>(
      (failure) async => Left(failure),
      (transactions) async {
        final planned = planOccurrences(
          transactions: transactions,
          today: now ?? DateTime.now(),
        );
        if (planned.isEmpty) return const Right(<TransactionEntity>[]);
        return transactionRepository.addTransactionsBatch(planned);
      },
    );
  }
}
