import 'dart:async';

import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/domain/usecases/category_usecases.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_filter.dart';
import 'package:due_day/features/transactions/domain/usecases/filter_transactions.dart';
import 'package:due_day/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_history_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_history_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

/// Load BLoC of the Transactions tab (TRX-005…TRX-007).
///
/// It keeps its own unfiltered subscription and filters in memory, so
/// changing a filter never reloads the app-wide `TransactionLoadBloc` that
/// drives bill reminders (TRX-006).
class TransactionHistoryBloc
    extends Bloc<TransactionHistoryEvent, TransactionHistoryState> {
  static const Duration searchDebounce = Duration(milliseconds: 300);

  final GetTransactions getTransactions;
  final GetCategories getCategories;
  final FilterTransactions filterTransactions;
  final DateTime Function() _now;

  late TransactionFilter _filter;
  List<TransactionEntity>? _transactions;
  List<CategoryEntity>? _categories;
  StreamSubscription? _subscription;

  TransactionHistoryBloc({
    required this.getTransactions,
    required this.getCategories,
    required this.filterTransactions,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(TransactionHistoryInitial()) {
    _filter = _defaultFilter;
    on<TransactionHistoryLoadRequested>(_onLoadRequested);
    on<TransactionHistoryPresetApplied>(
      (event, emit) => _apply(event.filter, emit),
    );
    on<TransactionHistoryMonthChanged>(
      (event, emit) => _apply(
        _filter.copyWith(month: event.month, clearMonth: event.month == null),
        emit,
      ),
    );
    on<TransactionHistoryCategoryChanged>(
      (event, emit) => _apply(
        TransactionFilter(
          month: _filter.month,
          categoryId: event.categoryId,
          uncategorizedOnly: event.uncategorizedOnly,
          accountId: _filter.accountId,
          type: _filter.type,
          query: _filter.query,
        ),
        emit,
      ),
    );
    on<TransactionHistoryAccountChanged>(
      (event, emit) => _apply(
        _filter.copyWith(
          accountId: event.accountId,
          clearAccount: event.accountId == null,
        ),
        emit,
      ),
    );
    on<TransactionHistoryTypeChanged>(
      (event, emit) => _apply(
        _filter.copyWith(type: event.type, clearType: event.type == null),
        emit,
      ),
    );
    on<TransactionHistoryQueryChanged>(
      (event, emit) => _apply(_filter.copyWith(query: event.query), emit),
      transformer: (events, mapper) =>
          events.debounceTime(searchDebounce).switchMap(mapper),
    );
    on<TransactionHistoryFiltersCleared>(
      (event, emit) => _apply(_defaultFilter, emit),
    );
    on<TransactionHistoryDataUpdated>(_onDataUpdated);
    on<TransactionHistoryErrorOccurred>(
      (event, emit) => emit(TransactionHistoryError(event.failure)),
    );
  }

  TransactionFilter get _defaultFilter => TransactionFilter.forMonth(_now());

  Future<void> _onLoadRequested(
    TransactionHistoryLoadRequested event,
    Emitter<TransactionHistoryState> emit,
  ) async {
    _filter = event.preset ?? _defaultFilter;
    emit(TransactionHistoryLoading());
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
              add(TransactionHistoryErrorOccurred(failure));
              return;
            }
            add(
              TransactionHistoryDataUpdated(
                transactions: transactionsResult.getOrElse((_) => const []),
                categories: categoriesResult.getOrElse((_) => const []),
              ),
            );
          },
          onError: (Object? error) => add(
            TransactionHistoryErrorOccurred(
              GenericFailure(error?.toString() ?? 'Unknown error'),
            ),
          ),
        );
  }

  void _onDataUpdated(
    TransactionHistoryDataUpdated event,
    Emitter<TransactionHistoryState> emit,
  ) {
    _transactions = event.transactions;
    _categories = event.categories;
    _emitFiltered(emit);
  }

  void _apply(TransactionFilter filter, Emitter<TransactionHistoryState> emit) {
    _filter = filter;
    _emitFiltered(emit);
  }

  void _emitFiltered(Emitter<TransactionHistoryState> emit) {
    final transactions = _transactions;
    final categories = _categories;
    if (transactions == null || categories == null) return;

    emit(
      TransactionHistoryLoaded(
        transactions: filterTransactions(
          transactions: transactions,
          categories: categories,
          filter: _filter,
        ),
        filter: _filter,
        isFiltered: _filter != _defaultFilter,
      ),
    );
  }

  @override
  Future<void> close() {
    _subscription?.cancel();
    return super.close();
  }
}
