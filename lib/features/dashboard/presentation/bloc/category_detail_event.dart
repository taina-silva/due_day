import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:equatable/equatable.dart';

abstract class CategoryDetailEvent extends Equatable {
  const CategoryDetailEvent();

  @override
  List<Object?> get props => [];
}

/// Starts listening to the spending of [categoryId] in [month] (DSH-014).
/// A null [categoryId] is the Uncategorized group.
class CategoryDetailLoadRequested extends CategoryDetailEvent {
  final DateTime month;
  final String? categoryId;

  const CategoryDetailLoadRequested({
    required this.month,
    required this.categoryId,
  });

  @override
  List<Object?> get props => [month, categoryId];
}

class CategoryDetailDataUpdated extends CategoryDetailEvent {
  final List<TransactionEntity> transactions;
  final List<CategoryEntity> categories;

  const CategoryDetailDataUpdated({
    required this.transactions,
    required this.categories,
  });

  @override
  List<Object?> get props => [transactions, categories];
}

class CategoryDetailErrorOccurred extends CategoryDetailEvent {
  final Failure failure;

  const CategoryDetailErrorOccurred(this.failure);

  @override
  List<Object?> get props => [failure];
}
