import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_filter.dart';
import 'package:equatable/equatable.dart';

abstract class TransactionHistoryEvent extends Equatable {
  const TransactionHistoryEvent();

  @override
  List<Object?> get props => [];
}

/// Starts listening to every transaction and category (TRX-005).
class TransactionHistoryLoadRequested extends TransactionHistoryEvent {
  /// Filters to start with (e.g. from Home, DSH-012); the current month when
  /// null.
  final TransactionFilter? preset;

  const TransactionHistoryLoadRequested({this.preset});

  @override
  List<Object?> get props => [preset];
}

/// Replaces all filters, e.g. when Home opens the tab already filtered.
class TransactionHistoryPresetApplied extends TransactionHistoryEvent {
  final TransactionFilter filter;

  const TransactionHistoryPresetApplied(this.filter);

  @override
  List<Object?> get props => [filter];
}

/// Null [month] means "All months" (TRX-006).
class TransactionHistoryMonthChanged extends TransactionHistoryEvent {
  final DateTime? month;

  const TransactionHistoryMonthChanged(this.month);

  @override
  List<Object?> get props => [month];
}

/// One category, or the Uncategorized group, or neither (both unset).
class TransactionHistoryCategoryChanged extends TransactionHistoryEvent {
  final String? categoryId;
  final bool uncategorizedOnly;

  const TransactionHistoryCategoryChanged({
    this.categoryId,
    this.uncategorizedOnly = false,
  });

  @override
  List<Object?> get props => [categoryId, uncategorizedOnly];
}

class TransactionHistoryAccountChanged extends TransactionHistoryEvent {
  final String? accountId;

  const TransactionHistoryAccountChanged(this.accountId);

  @override
  List<Object?> get props => [accountId];
}

class TransactionHistoryTypeChanged extends TransactionHistoryEvent {
  final TransactionType? type;

  const TransactionHistoryTypeChanged(this.type);

  @override
  List<Object?> get props => [type];
}

/// Search text (TRX-007); applied after a short pause in typing.
class TransactionHistoryQueryChanged extends TransactionHistoryEvent {
  final String query;

  const TransactionHistoryQueryChanged(this.query);

  @override
  List<Object?> get props => [query];
}

/// Back to the current month with nothing else (TRX-006).
class TransactionHistoryFiltersCleared extends TransactionHistoryEvent {
  const TransactionHistoryFiltersCleared();
}

class TransactionHistoryDataUpdated extends TransactionHistoryEvent {
  final List<TransactionEntity> transactions;
  final List<CategoryEntity> categories;

  const TransactionHistoryDataUpdated({
    required this.transactions,
    required this.categories,
  });

  @override
  List<Object?> get props => [transactions, categories];
}

class TransactionHistoryErrorOccurred extends TransactionHistoryEvent {
  final Failure failure;

  const TransactionHistoryErrorOccurred(this.failure);

  @override
  List<Object?> get props => [failure];
}
