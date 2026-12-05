import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/usecases/sync_recurring_transactions.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/transaction_test_helpers.dart';

void main() {
  late MockTransactionRepository repository;
  late MockAccountRepository accountRepository;
  late SyncRecurringTransactions usecase;

  final now = DateTime(2026, 10, 6);

  final template = TransactionEntity(
    id: 'rent',
    userId: 'user-1',
    type: TransactionType.expense,
    amount: 2000,
    accountFrom: 'acc-1',
    dueDate: DateTime(2026, 8, 10),
    paid: true,
    paidDate: DateTime(2026, 8, 10),
    isRecurring: true,
    frequency: TransactionFrequency.monthly,
    description: 'Rent',
    createdAt: DateTime(2026, 8, 10),
  );

  setUp(() {
    repository = MockTransactionRepository();
    accountRepository = MockAccountRepository();
    usecase = SyncRecurringTransactions(transactionRepository: repository);

    when(() => repository.addTransactionsBatch(any())).thenAnswer((
      invocation,
    ) async {
      return Right(
        invocation.positionalArguments.first as List<TransactionEntity>,
      );
    });
  });

  setUpAll(() {
    registerFallbackValue(<TransactionEntity>[]);
  });

  test('TRX-014: creates the missing occurrences in one batch, unpaid, without '
      'touching accounts', () async {
    when(
      () => repository.getTransactions(),
    ).thenAnswer((_) => Stream.value(Right([template])));

    final result = await usecase(now: now);

    final created = result.getOrElse((_) => []);
    expect(created.map((tx) => tx.dueDate), [
      DateTime(2026, 9, 10),
      DateTime(2026, 10, 10),
      DateTime(2026, 11, 10),
    ]);
    expect(created.every((tx) => !tx.paid && tx.paidDate == null), isTrue);
    verify(() => repository.addTransactionsBatch(any())).called(1);
    verifyZeroInteractions(accountRepository);
  });

  test('TRX-014: creates nothing when every occurrence exists', () async {
    final existing = [
      for (final month in [9, 10, 11])
        template.copyWith(
          id: 'occ-$month',
          isRecurring: false,
          paid: false,
          parentRecurringId: 'rent',
          dueDate: DateTime(2026, month, 10),
          frequency: TransactionFrequency.none,
        ),
    ];
    when(
      () => repository.getTransactions(),
    ).thenAnswer((_) => Stream.value(Right([template, ...existing])));

    final result = await usecase(now: DateTime(2026, 10, 7));

    expect(result.getOrElse((_) => [tTransactionEntity]), isEmpty);
    verifyNever(() => repository.addTransactionsBatch(any()));
  });

  test('TRX-014: ignores weekly templates', () async {
    when(() => repository.getTransactions()).thenAnswer(
      (_) => Stream.value(
        Right([template.copyWith(frequency: TransactionFrequency.weekly)]),
      ),
    );

    final result = await usecase(now: now);

    expect(result.getOrElse((_) => [tTransactionEntity]), isEmpty);
    verifyNever(() => repository.addTransactionsBatch(any()));
  });

  test('returns the failure when the transactions cannot be read', () async {
    when(
      () => repository.getTransactions(),
    ).thenAnswer((_) => Stream.value(const Left(ServerFailure('offline'))));

    final result = await usecase(now: now);

    expect(result.isLeft(), isTrue);
    verifyNever(() => repository.addTransactionsBatch(any()));
  });
}
