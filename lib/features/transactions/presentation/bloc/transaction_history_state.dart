import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_filter.dart';
import 'package:equatable/equatable.dart';

abstract class TransactionHistoryState extends Equatable {
  const TransactionHistoryState();

  @override
  List<Object?> get props => [];
}

class TransactionHistoryInitial extends TransactionHistoryState {}

class TransactionHistoryLoading extends TransactionHistoryState {}

class TransactionHistoryLoaded extends TransactionHistoryState {
  /// The transactions that pass [filter], newest first.
  final List<TransactionEntity> transactions;
  final TransactionFilter filter;

  /// Whether [filter] differs from the default view (current month only).
  final bool isFiltered;

  const TransactionHistoryLoaded({
    required this.transactions,
    required this.filter,
    required this.isFiltered,
  });

  @override
  List<Object?> get props => [transactions, filter, isFiltered];
}

class TransactionHistoryError extends TransactionHistoryState {
  final Failure failure;

  const TransactionHistoryError(this.failure);

  @override
  List<Object?> get props => [failure];
}
