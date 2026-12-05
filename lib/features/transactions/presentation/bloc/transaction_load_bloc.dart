import 'dart:async';

import 'package:due_day/features/transactions/domain/usecases/sync_recurring_transactions.dart';
import 'package:due_day/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class TransactionLoadBloc
    extends Bloc<TransactionLoadEvent, TransactionLoadState> {
  final GetTransactions getTransactions;
  final SyncRecurringTransactions syncRecurringTransactions;

  StreamSubscription? _transactionsSubscription;

  TransactionLoadBloc({
    required this.getTransactions,
    required this.syncRecurringTransactions,
  }) : super(TransactionInitial()) {
    on<LoadTransactions>(_onLoadTransactions);
    on<TransactionsUpdated>(_onTransactionsUpdated);
    on<TransactionLoadFailed>(_onTransactionLoadFailed);
    on<SyncRecurringTransactionsRequested>(
      _onSyncRecurringTransactionsRequested,
    );
  }

  void _onLoadTransactions(
    LoadTransactions event,
    Emitter<TransactionLoadState> emit,
  ) {
    emit(TransactionLoading());
    _transactionsSubscription?.cancel();
    _transactionsSubscription =
        getTransactions(
          startDate: event.startDate,
          endDate: event.endDate,
          categoryId: event.categoryId,
          type: event.type,
          frequency: event.frequency,
        ).listen((result) {
          result.fold(
            (failure) => add(TransactionLoadFailed(failure)),
            (transactions) => add(TransactionsUpdated(transactions)),
          );
        });
  }

  void _onTransactionLoadFailed(
    TransactionLoadFailed event,
    Emitter<TransactionLoadState> emit,
  ) {
    emit(TransactionError(failure: event.failure));
  }

  void _onTransactionsUpdated(
    TransactionsUpdated event,
    Emitter<TransactionLoadState> emit,
  ) {
    emit(TransactionLoaded(transactions: event.transactions));
  }

  /// Creates the missing occurrences of recurring templates (TRX-014). Their
  /// reminders follow from the transactions stream (SCH-006); a failure just
  /// leaves them for the next app start.
  Future<void> _onSyncRecurringTransactionsRequested(
    SyncRecurringTransactionsRequested event,
    Emitter<TransactionLoadState> emit,
  ) async {
    await syncRecurringTransactions();
  }

  @override
  Future<void> close() {
    _transactionsSubscription?.cancel();
    return super.close();
  }
}
