import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:equatable/equatable.dart';

/// A scheduled transaction an import line pays (IMP-015). Carries the
/// category it had before so category counters stay correct.
class MatchedTransactionUpdate extends Equatable {
  final TransactionEntity transaction;
  final String? previousCategoryId;

  const MatchedTransactionUpdate({
    required this.transaction,
    required this.previousCategoryId,
  });

  @override
  List<Object?> get props => [transaction, previousCategoryId];
}
