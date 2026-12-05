import 'dart:convert';
import 'dart:io';

import 'package:due_day/core/errors/exceptions.dart';
import 'package:due_day/core/observability/observability_service.dart';
import 'package:due_day/core/services/statement_file_picker_service.dart';
import 'package:due_day/features/categories/data/models/category_rule_model.dart';
import 'package:due_day/features/categories/domain/entities/category_kind.dart';
import 'package:due_day/features/categories/domain/entities/category_rule_entity.dart';
import 'package:due_day/features/statement_import/data/datasources/card_bill_csv_statement_parser.dart';
import 'package:due_day/features/statement_import/data/datasources/csv_statement_parser.dart';
import 'package:due_day/features/statement_import/data/datasources/ofx_statement_parser.dart';
import 'package:due_day/features/statement_import/data/datasources/statement_import_remote_data_source.dart';
import 'package:due_day/features/statement_import/data/repositories/statement_import_repository_impl.dart';
import 'package:due_day/features/statement_import/domain/entities/matched_transaction_update.dart';
import 'package:due_day/features/statement_import/domain/entities/statement_format.dart';
import 'package:due_day/features/statement_import/domain/errors/statement_import_failures.dart';
import 'package:due_day/features/transactions/data/models/transaction_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../transactions/helpers/transaction_test_helpers.dart';
import '../../helpers/statement_import_test_helpers.dart';

void main() {
  late MockTransactionRepository transactionRepository;
  late MockStatementImportRemoteDataSource remoteDataSource;
  late StatementImportRepositoryImpl repository;

  const fixtures = 'test/features/statement_import/fixtures';

  setUpAll(() {
    registerFallbackValue(<TransactionModel>[]);
    registerFallbackValue(<MatchedTransactionWrite>[]);
    registerFallbackValue(<CategoryRuleModel>[]);
  });

  setUp(() {
    transactionRepository = MockTransactionRepository();
    remoteDataSource = MockStatementImportRemoteDataSource();
    repository = StatementImportRepositoryImpl(
      ofxParser: OfxStatementParserImpl(),
      csvParser: CsvStatementParserImpl(),
      cardBillParser: CardBillCsvStatementParserImpl(),
      remoteDataSource: remoteDataSource,
      transactionRepository: transactionRepository,
      observability: ObservabilityServiceImpl(sinks: const []),
    );
  });

  String read(String name) => File('$fixtures/$name').readAsStringSync();

  StatementFormat formatOf(String content) => repository
      .parseStatement(content: content)
      .getOrElse((f) => fail('unexpected $f'))
      .first
      .format;

  group('parseStatement', () {
    test('IMP-003: detects Nubank OFX by content', () {
      expect(formatOf(read('sample_nubank.ofx')), StatementFormat.nubankOfx);
    });

    test('IMP-003: detects the checking CSV by its header', () {
      expect(formatOf(read('sample_nubank.csv')), StatementFormat.checkingCsv);
    });

    test(
      'IMP-003: renamed file — a card bill CSV is parsed as a card bill',
      () {
        // Content is what matters; there's no file name at all.
        expect(
          formatOf(read('sample_nubank_card.csv')),
          StatementFormat.cardBillCsv,
        );
      },
    );

    test('IMP-001: a PDF shows "unsupported file"', () {
      final pdfBytes = [
        ...'%PDF-1.7\n'.codeUnits,
        0xE2, 0xE3, 0xCF, 0xD3, // binary marker, invalid UTF-8
        ...'\n1 0 obj\n<< /Type /Catalog >>\nendobj\n'.codeUnits,
      ];

      final result = repository.parseStatement(
        content: decodeStatementBytes(pdfBytes),
      );

      expect(result, const Left(UnsupportedFileFormatFailure()));
    });

    test('IMP-001: unknown text is unsupported', () {
      expect(
        repository.parseStatement(content: 'hello,world\n1,2\n'),
        const Left(UnsupportedFileFormatFailure()),
      );
    });

    test('IMP-002: Latin-1 CSV — header recognized and memo decoded', () {
      final bytes = File(
        '$fixtures/sample_nubank_latin1.csv',
      ).readAsBytesSync();

      final parsed = repository
          .parseStatement(content: decodeStatementBytes(bytes))
          .getOrElse((f) => fail('unexpected $f'));

      expect(parsed.first.format, StatementFormat.checkingCsv);
      expect(parsed.first.memo, 'Padaria São João');
    });

    test('IMP-008: checking "Pagamento de fatura" is suggested as Ignored', () {
      final parsed = repository
          .parseStatement(content: read('sample_nubank.ofx'))
          .getOrElse((f) => fail('unexpected $f'));

      final billPayment = parsed.firstWhere(
        (t) => t.memo == 'Pagamento de fatura',
      );
      expect(billPayment.amount, isNegative);
      expect(billPayment.suggestedCategoryKind, CategoryKind.ignored);
      expect(
        parsed
            .where((t) => t.memo != 'Pagamento de fatura')
            .every((t) => t.suggestedCategoryKind == null),
        isTrue,
      );
    });
  });

  group('decodeStatementBytes', () {
    test('IMP-002: strips a UTF-8 BOM', () {
      final bytes = [0xEF, 0xBB, 0xBF, ...'date,title,amount'.codeUnits];

      expect(decodeStatementBytes(bytes), 'date,title,amount');
    });

    test('IMP-002: decodes valid UTF-8 as UTF-8', () {
      expect(decodeStatementBytes(utf8.encode('Descrição')), 'Descrição');
    });
  });

  group('confirmImport', () {
    test('IMP-010: delegates creates, matches and rules in one call and '
        'never touches accounts', () async {
      final created = tTransactionEntity.copyWith(id: 'tx-new');
      final matched = MatchedTransactionUpdate(
        transaction: tTransactionEntity.copyWith(id: 'tx-matched', paid: true),
        previousCategoryId: 'bills',
      );
      final rule = CategoryRuleEntity(
        key: 'expense:uber',
        categoryId: 'transport',
        updatedAt: DateTime(2026, 9, 1),
      );
      when(
        () => remoteDataSource.confirmImport(
          toCreate: any(named: 'toCreate'),
          toMarkPaid: any(named: 'toMarkPaid'),
          rules: any(named: 'rules'),
        ),
      ).thenAnswer((_) async {});

      final result = await repository.confirmImport(
        toCreate: [created],
        toMarkPaid: [matched],
        rules: [rule],
      );

      expect(result.isRight(), isTrue);
      final captured = verify(
        () => remoteDataSource.confirmImport(
          toCreate: captureAny(named: 'toCreate'),
          toMarkPaid: captureAny(named: 'toMarkPaid'),
          rules: captureAny(named: 'rules'),
        ),
      ).captured;
      expect((captured[0] as List<TransactionModel>).single.id, 'tx-new');
      final marked = captured[1] as List<MatchedTransactionWrite>;
      expect(marked.single.transaction.id, 'tx-matched');
      expect(marked.single.previousCategoryId, 'bills');
      expect(
        (captured[2] as List<CategoryRuleModel>).single.key,
        'expense:uber',
      );
      verifyZeroInteractions(transactionRepository);
    });

    test('a data source failure becomes ImportPersistFailure', () async {
      when(
        () => remoteDataSource.confirmImport(
          toCreate: any(named: 'toCreate'),
          toMarkPaid: any(named: 'toMarkPaid'),
          rules: any(named: 'rules'),
        ),
      ).thenThrow(const ServerException('boom'));

      final result = await repository.confirmImport(
        toCreate: const [],
        toMarkPaid: const [],
        rules: const [],
      );

      expect(result.getLeft().toNullable(), isA<ImportPersistFailure>());
    });
  });
}
