import 'package:due_day/features/categories/domain/entities/category_rule_entity.dart';
import 'package:due_day/features/statement_import/domain/entities/import_review_item.dart';
import 'package:due_day/features/statement_import/domain/entities/matched_transaction_update.dart';
import 'package:due_day/features/statement_import/domain/entities/parsed_statement_transaction.dart';
import 'package:due_day/features/statement_import/domain/entities/statement_format.dart';
import 'package:due_day/features/statement_import/domain/entities/statement_source.dart';
import 'package:due_day/features/statement_import/domain/errors/statement_import_failures.dart';
import 'package:due_day/features/statement_import/domain/usecases/confirm_import.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../transactions/helpers/transaction_test_helpers.dart';
import '../../helpers/statement_import_test_helpers.dart';

void main() {
  late MockStatementImportRepository mockRepository;
  late ConfirmImport useCase;

  setUpAll(() {
    registerFallbackValue(<TransactionEntity>[]);
    registerFallbackValue(<MatchedTransactionUpdate>[]);
    registerFallbackValue(<CategoryRuleEntity>[]);
  });

  setUp(() {
    mockRepository = MockStatementImportRepository();
    useCase = ConfirmImport(mockRepository);
    when(
      () => mockRepository.confirmImport(
        toCreate: any(named: 'toCreate'),
        toMarkPaid: any(named: 'toMarkPaid'),
        rules: any(named: 'rules'),
      ),
    ).thenAnswer((_) async => const Right(null));
  });

  final pendingDebit = ImportReviewItem(
    parsed: tParsedDebit,
    status: ImportReviewStatus.pendingNew,
    selectedForImport: true,
    categoryId: 'category-1',
    categoryName: 'Groceries',
    ruleKey: 'expense:fake comercio ltda',
  );

  final pendingCredit = ImportReviewItem(
    parsed: tParsedCredit,
    status: ImportReviewStatus.pendingNew,
    selectedForImport: true,
    ruleKey: 'income:ciclano de souza',
  );

  final deselectedItem = pendingDebit.copyWith(selectedForImport: false);

  final duplicateItem = ImportReviewItem(
    parsed: tParsedCredit,
    status: ImportReviewStatus.alreadyImported,
    selectedForImport: false,
  );

  Future<
    ({
      List<TransactionEntity> toCreate,
      List<MatchedTransactionUpdate> toMarkPaid,
      List<CategoryRuleEntity> rules,
    })
  >
  confirm(List<ImportReviewItem> items) async {
    await useCase(
      reviewItems: items,
      userId: 'user-1',
      destinationAccountId: 'acc-import-1',
    );
    final captured = verify(
      () => mockRepository.confirmImport(
        toCreate: captureAny(named: 'toCreate'),
        toMarkPaid: captureAny(named: 'toMarkPaid'),
        rules: captureAny(named: 'rules'),
      ),
    ).captured;
    return (
      toCreate: captured[0] as List<TransactionEntity>,
      toMarkPaid: captured[1] as List<MatchedTransactionUpdate>,
      rules: captured[2] as List<CategoryRuleEntity>,
    );
  }

  group('creating transactions', () {
    test('filters out deselected and already-imported items', () async {
      final written = await confirm([
        pendingDebit,
        deselectedItem,
        duplicateItem,
      ]);

      expect(written.toCreate, hasLength(1));
      expect(written.toCreate.single.externalId, tParsedDebit.externalId);
    });

    test('IMP-020: maps a negative amount to an expense and a positive one to '
        'income, with the memo as description', () async {
      final written = await confirm([pendingDebit, pendingCredit]);

      final expense = written.toCreate.firstWhere(
        (t) => t.externalId == tParsedDebit.externalId,
      );
      final income = written.toCreate.firstWhere(
        (t) => t.externalId == tParsedCredit.externalId,
      );

      expect(expense.type, TransactionType.expense);
      expect(expense.amount, 19.90);
      expect(expense.accountFrom, 'acc-import-1');
      expect(expense.accountTo, isNull);
      expect(expense.category, 'category-1');
      expect(expense.paid, isTrue);
      expect(expense.importSource, 'ofx');
      expect(expense.description, 'Compra no débito - FAKE COMERCIO LTDA');
      expect(expense.notes, isNull);

      expect(income.type, TransactionType.income);
      expect(income.amount, 1000.00);
      expect(income.accountTo, 'acc-import-1');
      expect(income.accountFrom, isNull);
    });
  });

  group('IMP-015: matched items pay the scheduled transaction', () {
    final scheduled = tScheduled(
      'electricity',
      DateTime(2026, 9, 10),
      180,
      category: 'bills',
    );
    final line = ParsedStatementTransaction(
      rawIdentifier: 'enel-1',
      externalId: 'enel-1|-19240',
      date: DateTime(2026, 9, 12),
      amount: -192.40,
      memo: 'Enel',
      source: StatementSource.ofx,
      format: StatementFormat.nubankOfx,
    );
    final matched = ImportReviewItem(
      parsed: line,
      status: ImportReviewStatus.pendingNew,
      selectedForImport: true,
      categoryId: 'bills',
      ruleKey: 'expense:enel',
      matchCandidates: [scheduled],
      matchedTransactionId: 'electricity',
    );

    test('marks it paid with the statement date, amount and account', () async {
      final written = await confirm([matched]);

      expect(written.toCreate, isEmpty);
      final update = written.toMarkPaid.single;
      expect(update.previousCategoryId, 'bills');
      expect(update.transaction.id, 'electricity');
      expect(update.transaction.paid, isTrue);
      expect(update.transaction.paidDate, DateTime(2026, 9, 12));
      expect(update.transaction.amount, 192.40);
      expect(update.transaction.accountFrom, 'acc-import-1');
      expect(update.transaction.externalId, line.externalId);
      expect(update.transaction.importSource, 'ofx');
      expect(update.transaction.description, 'Electricity');
      expect(update.transaction.notes, isNull);
      expect(update.transaction.category, 'bills');
    });

    test('keeps the scheduled category when the item has none', () async {
      final written = await confirm([matched.copyWith(clearCategory: true)]);

      expect(written.toMarkPaid.single.transaction.category, 'bills');
    });

    test('a changed category replaces the scheduled one', () async {
      final written = await confirm([matched.copyWith(categoryId: 'leisure')]);

      final update = written.toMarkPaid.single;
      expect(update.previousCategoryId, 'bills');
      expect(update.transaction.category, 'leisure');
    });
  });

  test('IMP-016: "Not this one" creates a new transaction', () async {
    final scheduled = tScheduled('electricity', DateTime(2026, 9, 10), 180);
    final item = pendingDebit.copyWith(
      matchCandidates: [scheduled],
      clearMatch: true,
    );

    final written = await confirm([item]);

    expect(written.toMarkPaid, isEmpty);
    expect(written.toCreate, hasLength(1));
  });

  group('IMP-012: learned rules', () {
    test('categorized items teach a rule; uncategorized ones do not', () async {
      final written = await confirm([pendingDebit, pendingCredit]);

      expect(written.rules.map((r) => (r.key, r.categoryId)), [
        ('expense:fake comercio ltda', 'category-1'),
      ]);
    });

    test('matched items teach a rule too', () async {
      final scheduled = tScheduled('s', DateTime(2026, 9, 10), 20);
      final written = await confirm([
        pendingDebit.copyWith(
          matchCandidates: [scheduled],
          matchedTransactionId: 's',
        ),
      ]);

      expect(written.rules.single.key, 'expense:fake comercio ltda');
    });

    test(
      'unselected items and items without a key leave rules alone',
      () async {
        final written = await confirm([
          deselectedItem,
          ImportReviewItem(
            parsed: tParsedCredit,
            status: ImportReviewStatus.pendingNew,
            selectedForImport: true,
            categoryId: 'category-1',
          ),
        ]);

        expect(written.rules, isEmpty);
      },
    );

    test('the same key twice keeps the last category', () async {
      final written = await confirm([
        pendingDebit,
        pendingDebit.copyWith(categoryId: 'category-2'),
      ]);

      expect(written.rules.single.categoryId, 'category-2');
    });
  });

  group('IMP-019: summary', () {
    test('counts created, matched, duplicates and unselected', () async {
      final scheduled = tScheduled('s', DateTime(2026, 9, 10), 20);
      final result = await useCase(
        reviewItems: [
          pendingDebit,
          pendingCredit,
          pendingDebit.copyWith(
            matchCandidates: [scheduled],
            matchedTransactionId: 's',
          ),
          deselectedItem,
          duplicateItem,
        ],
        userId: 'user-1',
        destinationAccountId: 'acc-import-1',
      );

      result.fold((l) => fail('Should not be left'), (summary) {
        expect(summary.importedCount, 2);
        expect(summary.matchedCount, 1);
        expect(summary.skippedDuplicateCount, 1);
        expect(summary.skippedByUserCount, 1);
      });
    });
  });

  test('propagates a repository failure', () async {
    when(
      () => mockRepository.confirmImport(
        toCreate: any(named: 'toCreate'),
        toMarkPaid: any(named: 'toMarkPaid'),
        rules: any(named: 'rules'),
      ),
    ).thenAnswer((_) async => const Left(ImportPersistFailure()));

    final result = await useCase(
      reviewItems: [pendingDebit],
      userId: 'user-1',
      destinationAccountId: 'acc-import-1',
    );

    expect(result, const Left(ImportPersistFailure()));
  });
}
