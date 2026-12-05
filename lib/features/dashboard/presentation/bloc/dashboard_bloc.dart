import 'dart:async';

import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/domain/usecases/category_usecases.dart';
import 'package:due_day/features/dashboard/domain/usecases/get_dashboard_summary.dart';
import 'package:due_day/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:due_day/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:rxdart/rxdart.dart';

class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final GetDashboardSummary getDashboardSummary;
  final GetTransactions getTransactions;
  final GetCategories getCategories;
  final DateTime Function() _now;

  late DateTime _selectedMonth;
  List<TransactionEntity>? _lastTransactions;
  List<CategoryEntity>? _lastCategories;
  StreamSubscription? _dashboardDataSubscription;

  DashboardBloc({
    required this.getDashboardSummary,
    required this.getTransactions,
    required this.getCategories,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(DashboardInitial()) {
    final today = _now();
    _selectedMonth = DateTime(today.year, today.month);
    on<DashboardLoadRequested>(_onLoadRequested);
    on<DashboardMonthChanged>(_onMonthChanged);
    on<DashboardDataUpdated>(_onDataUpdated);
    on<DashboardErrorOccurred>(_onDashboardErrorOccurred);
  }

  /// First day of the month on screen (DSH-001).
  DateTime get selectedMonth => _selectedMonth;

  Future<void> _onLoadRequested(
    DashboardLoadRequested event,
    Emitter<DashboardState> emit,
  ) async {
    if (_dashboardDataSubscription != null) {
      if (event.forceRefresh) {
        await _dashboardDataSubscription?.cancel();
      } else {
        // Already listening
        return;
      }
    }

    emit(DashboardLoading());

    // Totals cover every account (DSH-016) and carry no balances (DSH-007).
    _dashboardDataSubscription =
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
              add(DashboardErrorOccurred(failure));
              return;
            }
            add(
              DashboardDataUpdated(
                transactions: transactionsResult.getOrElse((_) => const []),
                categories: categoriesResult.getOrElse((_) => const []),
              ),
            );
          },
          onError: (error) {
            add(
              DashboardErrorOccurred(
                GenericFailure(error?.toString() ?? 'Unknown error'),
              ),
            );
          },
        );
  }

  void _onDataUpdated(
    DashboardDataUpdated event,
    Emitter<DashboardState> emit,
  ) {
    _lastTransactions = event.transactions;
    _lastCategories = event.categories;
    _emitSummary(emit);
  }

  void _emitSummary(Emitter<DashboardState> emit) {
    final transactions = _lastTransactions;
    final categories = _lastCategories;
    if (transactions == null || categories == null) return;

    final summary = getDashboardSummary(
      month: _selectedMonth,
      today: _now(),
      transactions: transactions,
      categories: categories,
    );

    emit(DashboardLoaded(summary));
  }

  Future<void> _onDashboardErrorOccurred(
    DashboardErrorOccurred event,
    Emitter<DashboardState> emit,
  ) async {
    emit(DashboardError(event.failure));
  }

  void _onMonthChanged(
    DashboardMonthChanged event,
    Emitter<DashboardState> emit,
  ) {
    _selectedMonth = DateTime(event.month.year, event.month.month);
    _emitSummary(emit);
  }

  @override
  Future<void> close() {
    _dashboardDataSubscription?.cancel();
    return super.close();
  }
}
