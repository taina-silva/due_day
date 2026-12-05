import 'package:bloc_test/bloc_test.dart';
import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/categories/domain/usecases/category_usecases.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_filter.dart';
import 'package:due_day/features/transactions/domain/usecases/filter_transactions.dart';
import 'package:due_day/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_history_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_history_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_history_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../dashboard/helpers/dashboard_domain_helpers.dart';

class _MockGetTransactions extends Mock implements GetTransactions {}

class _MockGetCategories extends Mock implements GetCategories {}

void main() {
  late _MockGetTransactions getTransactions;
  late _MockGetCategories getCategories;

  final tNow = DateTime(2026, 10, 6);
  final october = TransactionFilter.forMonth(tNow);

  final bakery = testTx(
    type: TransactionType.expense,
    amount: 10,
    categoryId: testFood.id,
    paidDate: DateTime(2026, 10, 2),
    notes: 'Padaria',
  );
  final uber = testTx(
    type: TransactionType.expense,
    amount: 20,
    paidDate: DateTime(2026, 10, 3),
    notes: 'Uber',
  );
  final august = testTx(
    type: TransactionType.expense,
    amount: 30,
    categoryId: testFood.id,
    paidDate: DateTime(2026, 8, 3),
    notes: 'Padaria velha',
  );
  final all = [bakery, uber, august];

  setUp(() {
    getTransactions = _MockGetTransactions();
    getCategories = _MockGetCategories();
    when(() => getTransactions()).thenAnswer((_) => Stream.value(Right(all)));
    when(
      () => getCategories(),
    ).thenAnswer((_) => Stream.value(Right(testCategories)));
  });

  TransactionHistoryBloc build() => TransactionHistoryBloc(
    getTransactions: getTransactions,
    getCategories: getCategories,
    filterTransactions: FilterTransactions(),
    now: () => tNow,
  );

  TransactionHistoryLoaded loaded(
    List<TransactionEntity> transactions,
    TransactionFilter filter, {
    bool isFiltered = false,
  }) => TransactionHistoryLoaded(
    transactions: transactions,
    filter: filter,
    isFiltered: isFiltered,
  );

  Future<void> load(TransactionHistoryBloc bloc) async {
    bloc.add(const TransactionHistoryLoadRequested());
    await Future<void>.delayed(Duration.zero);
  }

  blocTest<TransactionHistoryBloc, TransactionHistoryState>(
    'TRX-005: opens on the current month, newest first',
    build: build,
    act: (bloc) => bloc.add(const TransactionHistoryLoadRequested()),
    expect: () => [
      TransactionHistoryLoading(),
      loaded([uber, bakery], october),
    ],
  );

  blocTest<TransactionHistoryBloc, TransactionHistoryState>(
    'TRX-006: a preset (from Home) replaces the default month',
    build: build,
    act: (bloc) => bloc.add(
      const TransactionHistoryLoadRequested(
        preset: TransactionFilter(uncategorizedOnly: true),
      ),
    ),
    expect: () => [
      TransactionHistoryLoading(),
      loaded(
        [uber],
        const TransactionFilter(uncategorizedOnly: true),
        isFiltered: true,
      ),
    ],
  );

  blocTest<TransactionHistoryBloc, TransactionHistoryState>(
    'TRX-006: month, category, account, and type events narrow the list',
    build: build,
    act: (bloc) async {
      await load(bloc);
      bloc
        ..add(const TransactionHistoryMonthChanged(null))
        ..add(const TransactionHistoryCategoryChanged(categoryId: 'cat-food'))
        ..add(const TransactionHistoryTypeChanged(TransactionType.expense));
    },
    skip: 2,
    expect: () => [
      loaded(
        [uber, bakery, august],
        const TransactionFilter(),
        isFiltered: true,
      ),
      loaded(
        [bakery, august],
        const TransactionFilter(categoryId: 'cat-food'),
        isFiltered: true,
      ),
      loaded(
        [bakery, august],
        const TransactionFilter(
          categoryId: 'cat-food',
          type: TransactionType.expense,
        ),
        isFiltered: true,
      ),
    ],
  );

  blocTest<TransactionHistoryBloc, TransactionHistoryState>(
    'TRX-007: the search waits 300 ms and keeps only the last text',
    build: build,
    act: (bloc) async {
      await load(bloc);
      bloc
        ..add(const TransactionHistoryQueryChanged('p'))
        ..add(const TransactionHistoryQueryChanged('pad'));
    },
    wait: const Duration(milliseconds: 400),
    skip: 2,
    expect: () => [
      loaded(
        [bakery],
        const TransactionFilter(
          query: 'pad',
        ).copyWith(month: DateTime(2026, 10)),
        isFiltered: true,
      ),
    ],
  );

  blocTest<TransactionHistoryBloc, TransactionHistoryState>(
    'TRX-006: clearing returns the current month with nothing else',
    build: build,
    act: (bloc) async {
      await load(bloc);
      bloc
        ..add(const TransactionHistoryMonthChanged(null))
        ..add(const TransactionHistoryFiltersCleared());
    },
    skip: 3,
    expect: () => [
      loaded([uber, bakery], october),
    ],
  );

  blocTest<TransactionHistoryBloc, TransactionHistoryState>(
    'TRX-006: a data update keeps the active filters',
    build: build,
    act: (bloc) async {
      await load(bloc);
      bloc.add(const TransactionHistoryMonthChanged(null));
      bloc.add(
        TransactionHistoryDataUpdated(
          transactions: [august],
          categories: testCategories,
        ),
      );
    },
    skip: 3,
    expect: () => [
      loaded([august], const TransactionFilter(), isFiltered: true),
    ],
  );

  blocTest<TransactionHistoryBloc, TransactionHistoryState>(
    'emits [Loading, Error] when the transactions stream fails',
    build: () {
      when(() => getTransactions()).thenAnswer(
        (_) => Stream.value(const Left(ServerFailure('Transactions error'))),
      );
      return build();
    },
    act: (bloc) => bloc.add(const TransactionHistoryLoadRequested()),
    expect: () => [
      TransactionHistoryLoading(),
      const TransactionHistoryError(ServerFailure('Transactions error')),
    ],
  );

  test(
    'TRX-006: the bloc reads transactions without any filter arguments',
    () async {
      final bloc = build();
      await load(bloc);

      verify(() => getTransactions()).called(1);
      await bloc.close();
    },
  );
}
