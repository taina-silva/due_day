import 'package:bloc_test/bloc_test.dart';
import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/transaction_test_helpers.dart';

void main() {
  late MockGetTransactions mockGetTransactions;
  late MockSyncRecurringTransactions mockSyncRecurringTransactions;
  late TransactionLoadBloc transactionLoadBloc;

  setUp(() {
    mockGetTransactions = MockGetTransactions();
    mockSyncRecurringTransactions = MockSyncRecurringTransactions();

    transactionLoadBloc = TransactionLoadBloc(
      getTransactions: mockGetTransactions,
      syncRecurringTransactions: mockSyncRecurringTransactions,
    );
  });

  tearDown(() {
    transactionLoadBloc.close();
  });

  void stubGetTransactions(
    Stream<Either<Failure, List<TransactionEntity>>> stream,
  ) {
    when(
      () => mockGetTransactions(
        startDate: any(named: 'startDate'),
        endDate: any(named: 'endDate'),
        categoryId: any(named: 'categoryId'),
        type: any(named: 'type'),
        frequency: any(named: 'frequency'),
      ),
    ).thenAnswer((_) => stream);
  }

  test('initial state should be TransactionInitial', () {
    expect(transactionLoadBloc.state, equals(TransactionInitial()));
  });

  group('LoadTransactions Event', () {
    blocTest<TransactionLoadBloc, TransactionLoadState>(
      'should emit [TransactionLoading, TransactionLoaded] on success',
      build: () {
        stubGetTransactions(Stream.value(Right([tTransactionEntity])));
        return transactionLoadBloc;
      },
      act: (bloc) => bloc.add(const LoadTransactions()),
      expect: () => [
        TransactionLoading(),
        TransactionLoaded(transactions: [tTransactionEntity]),
      ],
    );

    blocTest<TransactionLoadBloc, TransactionLoadState>(
      'should emit [TransactionLoading, TransactionError] on stream failure',
      build: () {
        stubGetTransactions(
          Stream.value(const Left(ServerFailure('Fetch failed'))),
        );
        return transactionLoadBloc;
      },
      act: (bloc) => bloc.add(const LoadTransactions()),
      expect: () => [
        TransactionLoading(),
        const TransactionError(failure: ServerFailure('Fetch failed')),
      ],
    );

    blocTest<TransactionLoadBloc, TransactionLoadState>(
      'SCH-006: loading transactions does not schedule anything (reminders '
      'belong to RemindersBloc)',
      build: () {
        stubGetTransactions(Stream.value(const Right([])));
        return transactionLoadBloc;
      },
      act: (bloc) => bloc.add(const LoadTransactions()),
      expect: () => [TransactionLoading(), isA<TransactionLoaded>()],
    );
  });

  group('SyncRecurringTransactionsRequested', () {
    blocTest<TransactionLoadBloc, TransactionLoadState>(
      'TRX-014: asks the use case to create the missing occurrences',
      build: () {
        when(
          () => mockSyncRecurringTransactions(),
        ).thenAnswer((_) async => const Right(<TransactionEntity>[]));
        return transactionLoadBloc;
      },
      act: (bloc) => bloc.add(SyncRecurringTransactionsRequested()),
      expect: () => <TransactionLoadState>[],
      verify: (_) {
        verify(() => mockSyncRecurringTransactions()).called(1);
      },
    );
  });
}
