import 'dart:async';

import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/categories/domain/usecases/category_usecases.dart';
import 'package:due_day/features/dashboard/domain/usecases/get_category_detail.dart';
import 'package:due_day/features/dashboard/presentation/bloc/category_detail_event.dart';
import 'package:due_day/features/dashboard/presentation/bloc/category_detail_state.dart';
import 'package:due_day/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

/// Load BLoC of the category detail page (DSH-014).
class CategoryDetailBloc
    extends Bloc<CategoryDetailEvent, CategoryDetailState> {
  final GetCategoryDetail getCategoryDetail;
  final GetTransactions getTransactions;
  final GetCategories getCategories;
  final DateTime Function() _now;

  DateTime? _month;
  String? _categoryId;
  StreamSubscription? _subscription;

  CategoryDetailBloc({
    required this.getCategoryDetail,
    required this.getTransactions,
    required this.getCategories,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(CategoryDetailInitial()) {
    on<CategoryDetailLoadRequested>(_onLoadRequested);
    on<CategoryDetailDataUpdated>(_onDataUpdated);
    on<CategoryDetailErrorOccurred>(_onErrorOccurred);
  }

  Future<void> _onLoadRequested(
    CategoryDetailLoadRequested event,
    Emitter<CategoryDetailState> emit,
  ) async {
    _month = event.month;
    _categoryId = event.categoryId;
    emit(CategoryDetailLoading());
    await _subscription?.cancel();
    _subscription =
        Rx.combineLatest2(
          getTransactions(),
          getCategories(),
          (transactionsResult, categoriesResult) =>
              (transactionsResult, categoriesResult),
        ).listen(
          (results) {
            final (transactionsResult, categoriesResult) = results;
            final failure =
                transactionsResult.getLeft().toNullable() ??
                categoriesResult.getLeft().toNullable();
            if (failure != null) {
              add(CategoryDetailErrorOccurred(failure));
              return;
            }
            add(
              CategoryDetailDataUpdated(
                transactions: transactionsResult.getOrElse((_) => const []),
                categories: categoriesResult.getOrElse((_) => const []),
              ),
            );
          },
          onError: (Object? error) => add(
            CategoryDetailErrorOccurred(
              GenericFailure(error?.toString() ?? 'Unknown error'),
            ),
          ),
        );
  }

  void _onDataUpdated(
    CategoryDetailDataUpdated event,
    Emitter<CategoryDetailState> emit,
  ) {
    final month = _month;
    if (month == null) return;
    emit(
      CategoryDetailLoaded(
        getCategoryDetail(
          month: month,
          today: _now(),
          categoryId: _categoryId,
          transactions: event.transactions,
          categories: event.categories,
        ),
      ),
    );
  }

  void _onErrorOccurred(
    CategoryDetailErrorOccurred event,
    Emitter<CategoryDetailState> emit,
  ) {
    emit(CategoryDetailError(event.failure));
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
