import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/features/statement_import/domain/entities/import_review_item.dart';
import 'package:due_day/features/statement_import/domain/entities/parsed_statement_transaction.dart';
import 'package:due_day/features/statement_import/domain/entities/statement_format.dart';
import 'package:due_day/features/statement_import/domain/entities/statement_source.dart';
import 'package:due_day/features/statement_import/presentation/widgets/import_review_item_tile.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../transactions/helpers/transaction_test_helpers.dart';

void main() {
  const longMemo =
      'Compra no débito - MARIA DA SILVA COMERCIO DE ALIMENTOS LTDA - '
      'SAO PAULO';

  testWidgets('shows the full memo, wrapped, without truncation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('pt'),
        home: Scaffold(
          body: ImportReviewItemTile(
            item: ImportReviewItem(
              parsed: ParsedStatementTransaction(
                rawIdentifier: 'id-1',
                externalId: 'id-1|-2397',
                date: DateTime(2026, 8, 31),
                amount: -23.97,
                memo: longMemo,
                source: StatementSource.ofx,
                format: StatementFormat.nubankOfx,
              ),
              status: ImportReviewStatus.pendingNew,
              selectedForImport: true,
            ),
          ),
        ),
      ),
    );

    final memo = tester.widget<Text>(find.text(longMemo));
    expect(memo.maxLines, isNull);
    expect(memo.overflow, isNot(TextOverflow.ellipsis));
    // Wrapped onto more than one line.
    expect(
      tester.getSize(find.text(longMemo)).height,
      greaterThan(
        tester.getSize(find.text('Selecionar categoria')).height * 1.5,
      ),
    );
  });

  group('match chip (IMP-015, IMP-016)', () {
    final scheduled = tScheduled('electricity', DateTime(2026, 9, 10), 180);

    ImportReviewItem build({String? matchedId}) => ImportReviewItem(
      parsed: ParsedStatementTransaction(
        rawIdentifier: 'id-1',
        externalId: 'id-1|-19240',
        date: DateTime(2026, 9, 12),
        amount: -192.40,
        memo: 'Enel',
        source: StatementSource.ofx,
        format: StatementFormat.nubankOfx,
      ),
      status: ImportReviewStatus.pendingNew,
      selectedForImport: true,
      matchCandidates: [scheduled],
      matchedTransactionId: matchedId,
    );

    Future<void> pump(
      WidgetTester tester,
      ImportReviewItem item, {
      VoidCallback? onTapMatch,
    }) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: ImportReviewItemTile(item: item, onTapMatch: onTapMatch),
          ),
        ),
      );
    }

    testWidgets('a linked item reads "Pays <bill> · <due date>"', (
      tester,
    ) async {
      await pump(tester, build(matchedId: 'electricity'));

      expect(find.text('Pays Electricity · 9/10/2026'), findsOneWidget);
    });

    testWidgets('tapping the chip opens the match picker', (tester) async {
      var taps = 0;
      await pump(
        tester,
        build(matchedId: 'electricity'),
        onTapMatch: () => taps++,
      );

      await tester.tap(find.byKey(const Key('import_match_chip')));

      expect(taps, 1);
    });

    testWidgets('after "Not this one" the chip offers to link again', (
      tester,
    ) async {
      await pump(tester, build());

      expect(find.text('Not linked to a scheduled bill'), findsOneWidget);
    });

    testWidgets('the chip is at least 44x44', (tester) async {
      await pump(tester, build(matchedId: 'electricity'));

      final size = tester.getSize(find.byKey(const Key('import_match_chip')));
      expect(size.height, greaterThanOrEqualTo(44));
      expect(size.width, greaterThanOrEqualTo(44));
    });

    testWidgets('an item without candidates shows no chip', (tester) async {
      await pump(tester, build().copyWith(matchCandidates: const []));

      expect(find.byKey(const Key('import_match_chip')), findsNothing);
    });
  });
}
