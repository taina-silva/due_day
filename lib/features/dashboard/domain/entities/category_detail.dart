import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:equatable/equatable.dart';

/// One category's spending in a month (DSH-014).
class CategoryDetail extends Equatable {
  final DateTime month;

  /// Null for the Uncategorized group.
  final String? categoryId;
  final double total;

  /// What the category counted for in the comparison period (DSH-009); null
  /// when there is nothing to compare with.
  final double? previousTotal;

  /// The transactions counted in [total], newest effective date first.
  final List<TransactionEntity> transactions;

  const CategoryDetail({
    required this.month,
    required this.categoryId,
    required this.total,
    required this.transactions,
    this.previousTotal,
  });

  @override
  List<Object?> get props => [
    month,
    categoryId,
    total,
    previousTotal,
    transactions,
  ];
}
