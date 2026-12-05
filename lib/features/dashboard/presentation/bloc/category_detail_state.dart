import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/dashboard/domain/entities/category_detail.dart';
import 'package:equatable/equatable.dart';

abstract class CategoryDetailState extends Equatable {
  const CategoryDetailState();

  @override
  List<Object?> get props => [];
}

class CategoryDetailInitial extends CategoryDetailState {}

class CategoryDetailLoading extends CategoryDetailState {}

class CategoryDetailLoaded extends CategoryDetailState {
  final CategoryDetail detail;

  const CategoryDetailLoaded(this.detail);

  @override
  List<Object?> get props => [detail];
}

class CategoryDetailError extends CategoryDetailState {
  final Failure failure;

  const CategoryDetailError(this.failure);

  @override
  List<Object?> get props => [failure];
}
