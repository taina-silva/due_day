import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/domain/entities/category_kind.dart';
import 'package:due_day/features/categories/domain/entities/category_rule_entity.dart';
import 'package:due_day/features/categories/domain/entities/system_categories.dart';
import 'package:due_day/features/statement_import/domain/entities/import_review_item.dart';
import 'package:due_day/features/statement_import/domain/entities/parsed_statement_transaction.dart';
import 'package:due_day/features/statement_import/domain/entities/statement_format.dart';
import 'package:due_day/features/statement_import/domain/entities/statement_source.dart';
import 'package:due_day/features/statement_import/domain/usecases/build_review_list.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../categories/helpers/category_test_helpers.dart';
import '../../../transactions/helpers/transaction_test_helpers.dart';
import '../../helpers/statement_import_test_helpers.dart';

CategoryEntity category(String id, String name) => CategoryEntity(
  id: id,
  userId: 'user-1',
  name: name,
  color: '#000000',
  icon: 'icon',
  createdAt: DateTime(2026, 1, 1),
);

ParsedStatementTransaction parsedLine(
  String memo,
  double amount, {
  DateTime? date,
  String? id,
  CategoryKind? suggested,
  StatementFormat format = StatementFormat.nubankOfx,
}) => ParsedStatementTransaction(
  rawIdentifier: id ?? memo,
  externalId: id ?? memo,
  date: date ?? DateTime(2026, 9, 12),
  amount: amount,
  memo: memo,
  source: StatementSource.ofx,
  format: format,
  suggestedCategoryKind: suggested,
);

CategoryRuleEntity rule(String key, String categoryId) => CategoryRuleEntity(
  key: key,
  categoryId: categoryId,
  updatedAt: DateTime(2026, 8, 1),
);

void main() {
  late MockStatementImportRepository repository;
  late MockCategoryRuleRepository ruleRepository;
  late MockCategoryRepository categoryRepository;
  late MockTransactionRepository transactionRepository;
  late BuildReviewList useCase;

  final food = category('food', 'Food');
  final leisure = category('leisure', 'Leisure');

  void stub({
    Set<String> existing = const {},
    List<CategoryRuleEntity> rules = const [],
    List<CategoryEntity>? categories,
    List<TransactionEntity> scheduled = const [],
  }) {
    when(
      () => repository.findExistingExternalIds(any()),
    ).thenAnswer((_) async => Right(existing));
    when(() => ruleRepository.getRules()).thenAnswer((_) async => Right(rules));
    when(
      () => categoryRepository.getCategories(),
    ).thenAnswer((_) => Stream.value(Right(categories ?? [food, leisure])));
    when(
      () => transactionRepository.getUnpaidExpenses(),
    ).thenAnswer((_) async => Right(scheduled));
  }

  setUp(() {
    repository = MockStatementImportRepository();
    ruleRepository = MockCategoryRuleRepository();
    categoryRepository = MockCategoryRepository();
    transactionRepository = MockTransactionRepository();
    useCase = BuildReviewList(
      repository: repository,
      categoryRuleRepository: ruleRepository,
      categoryRepository: categoryRepository,
      transactionRepository: transactionRepository,
    );
    stub();
  });

  Future<List<ImportReviewItem>> build(
    List<ParsedStatementTransaction> parsed,
  ) async => (await useCase(parsed)).getOrElse((f) => fail('unexpected $f'));

  group('duplicates', () {
    test(
      'no existing externalIds: all items are pendingNew and selected',
      () async {
        final items = await build([tParsedDebit, tParsedCredit]);

        expect(items, hasLength(2));
        expect(
          items.every((i) => i.status == ImportReviewStatus.pendingNew),
          isTrue,
        );
        expect(items.every((i) => i.selectedForImport), isTrue);
      },
    );

    test('an existing externalId is alreadyImported and deselected', () async {
      stub(existing: {tParsedDebit.externalId});

      final items = await build([tParsedDebit, tParsedCredit]);

      expect(items[0].status, ImportReviewStatus.alreadyImported);
      expect(items[0].selectedForImport, isFalse);
      expect(items[1].status, ImportReviewStatus.pendingNew);
      expect(items[1].selectedForImport, isTrue);
    });

    test(
      'IMP-011: already imported items are not categorized or matched',
      () async {
        final line = parsedLine('Compra no débito - PADARIA', -20, id: 'dup');
        stub(
          existing: {'dup'},
          rules: [rule('expense:padaria', 'food')],
          scheduled: [tScheduled('bill', DateTime(2026, 9, 12), 20)],
        );

        final item = (await build([line])).single;

        expect(item.categoryId, isNull);
        expect(item.matchCandidates, isEmpty);
        expect(item.matchedTransactionId, isNull);
      },
    );
  });

  test('a repository failure is propagated', () async {
    when(
      () => repository.findExistingExternalIds(any()),
    ).thenAnswer((_) async => const Left(ServerFailure()));

    expect(await useCase([tParsedDebit]), const Left(ServerFailure()));
  });

  test('a failure loading rules is propagated', () async {
    when(
      () => ruleRepository.getRules(),
    ).thenAnswer((_) async => const Left(ServerFailure('rules')));

    expect(await useCase([tParsedDebit]), const Left(ServerFailure('rules')));
  });

  group('IMP-008 / IMP-009', () {
    test('bill payments arrive in Ignored (checking and card)', () async {
      final items = await build([
        parsedLine(
          'Pagamento de fatura',
          -2000,
          id: 'bill',
          suggested: CategoryKind.ignored,
        ),
        parsedLine(
          'Pagamento recebido',
          2000,
          id: 'card-pay',
          suggested: CategoryKind.ignored,
          format: StatementFormat.cardBillCsv,
        ),
      ]);

      expect(
        items.map((i) => i.categoryId),
        everyElement(SystemCategories.ignoredId),
      );
    });

    test('a card refund stays uncategorized', () async {
      final item = (await build([
        parsedLine('Estorno Loja', 40, id: 'r'),
      ])).single;

      expect(item.categoryId, isNull);
    });
  });

  group('IMP-011: learned rules', () {
    test('known merchant arrives categorized', () async {
      stub(rules: [rule('expense:padaria sao joao', 'food')]);

      final item = (await build([
        parsedLine('Compra no débito - PADARIA SAO JOAO', -25),
      ])).single;

      expect(item.categoryId, 'food');
      expect(item.categoryName, 'Food');
      expect(item.ruleKey, 'expense:padaria sao joao');
    });

    test('a rule applies to its direction only', () async {
      stub(rules: [rule('expense:joao da silva', 'food')]);

      final item = (await build([
        parsedLine('Transferência recebida - JOÃO DA SILVA', 50),
      ])).single;

      expect(item.categoryId, isNull);
      expect(item.ruleKey, 'income:joao da silva');
    });

    test('a rule pointing to a deleted category is ignored', () async {
      stub(rules: [rule('expense:cinema', 'gone')]);

      final item = (await build([parsedLine('Cinema', -40)])).single;

      expect(item.categoryId, isNull);
    });

    test('a learned rule wins over the built-in Ignored suggestion', () async {
      stub(rules: [rule('expense:pagamento de fatura', 'leisure')]);

      final item = (await build([
        parsedLine(
          'Pagamento de fatura',
          -2000,
          suggested: CategoryKind.ignored,
        ),
      ])).single;

      expect(item.categoryId, 'leisure');
    });

    test(
      'CAT-006: a first-time user has no rules, so everything arrives uncategorized',
      () async {
        final items = await build([tParsedDebit, tParsedCredit]);

        expect(items.map((i) => i.categoryId), everyElement(isNull));
      },
    );
  });

  group('IMP-014 / IMP-015: matches', () {
    test('an expense is pre-linked to the closest scheduled bill', () async {
      final bill = tScheduled(
        'bill',
        DateTime(2026, 9, 10),
        180,
        category: 'food',
      );
      stub(scheduled: [bill]);

      final item = (await build([parsedLine('Enel', -192.40)])).single;

      expect(item.matchCandidates, [bill]);
      expect(item.matchedTransactionId, 'bill');
      // The scheduled bill keeps its own category.
      expect(item.categoryId, 'food');
    });

    test('a scheduled category that was deleted is not applied', () async {
      stub(
        scheduled: [
          tScheduled('bill', DateTime(2026, 9, 10), 180, category: 'gone'),
        ],
      );

      final item = (await build([parsedLine('Enel', -192.40)])).single;

      expect(item.matchedTransactionId, 'bill');
      expect(item.categoryId, isNull);
    });

    test('income is never matched', () async {
      stub(scheduled: [tScheduled('bill', DateTime(2026, 9, 12), 100)]);

      final item = (await build([parsedLine('Salary', 100)])).single;

      expect(item.matchCandidates, isEmpty);
    });

    test('a scheduled bill goes to one line only', () async {
      stub(scheduled: [tScheduled('bill', DateTime(2026, 9, 10), 100)]);

      final items = await build([
        parsedLine('Far', -100, id: 'far', date: DateTime(2026, 9, 14)),
        parsedLine('Near', -100, id: 'near', date: DateTime(2026, 9, 10)),
      ]);

      expect(items[0].matchedTransactionId, isNull);
      expect(items[1].matchedTransactionId, 'bill');
    });
  });
}
