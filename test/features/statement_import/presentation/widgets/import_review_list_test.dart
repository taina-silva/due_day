import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/features/statement_import/domain/entities/import_review_item.dart';
import 'package:due_day/features/statement_import/domain/entities/parsed_statement_transaction.dart';
import 'package:due_day/features/statement_import/domain/entities/statement_format.dart';
import 'package:due_day/features/statement_import/domain/entities/statement_source.dart';
import 'package:due_day/features/statement_import/presentation/widgets/import_review_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../transactions/helpers/transaction_test_helpers.dart';

ImportReviewItem item(
  String memo, {
  String? categoryId,
  ImportReviewStatus status = ImportReviewStatus.pendingNew,
  bool selected = true,
  String? matchedId,
}) {
  final scheduled = tScheduled('bill', DateTime(2026, 9, 10), 100);
  return ImportReviewItem(
    parsed: ParsedStatementTransaction(
      rawIdentifier: memo,
      externalId: memo,
      date: DateTime(2026, 9, 12),
      amount: -10,
      memo: memo,
      source: StatementSource.ofx,
      format: StatementFormat.nubankOfx,
    ),
    status: status,
    selectedForImport: status == ImportReviewStatus.pendingNew && selected,
    categoryId: categoryId,
    categoryName: categoryId,
    matchCandidates: matchedId == null ? const [] : [scheduled],
    matchedTransactionId: matchedId,
  );
}

void main() {
  Future<void> pump(
    WidgetTester tester,
    List<ImportReviewItem> items, {
    void Function(int)? onTapMatch,
    void Function(int)? onTapCategory,
  }) async {
    tester.view.physicalSize = const Size(390, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(
          body: ImportReviewList(
            items: items,
            onToggleSelected: (_) {},
            onTapCategory: onTapCategory ?? (_) {},
            onTapMatch: onTapMatch ?? (_) {},
          ),
        ),
      ),
    );
  }

  double top(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  testWidgets('IMP-013: sections read Uncategorized, Categorized, then '
      'Already imported, with counts', (tester) async {
    await pump(tester, [
      item('Padaria', categoryId: 'food'),
      item('Mercado'),
      item('Uber'),
      item('Cinema', categoryId: 'leisure'),
      item('Old', status: ImportReviewStatus.alreadyImported),
    ]);

    expect(find.text('Uncategorized (2)'), findsOneWidget);
    expect(find.text('Categorized (2)'), findsOneWidget);
    expect(find.text('Already imported (1)'), findsOneWidget);

    expect(
      top(tester, 'Uncategorized (2)'),
      lessThan(top(tester, 'Categorized (2)')),
    );
    expect(
      top(tester, 'Categorized (2)'),
      lessThan(top(tester, 'Already imported (1)')),
    );
    // Uncategorized items come before categorized ones.
    expect(top(tester, 'Uber'), lessThan(top(tester, 'Padaria')));
    expect(top(tester, 'Mercado'), lessThan(top(tester, 'Cinema')));
  });

  testWidgets('IMP-013: assigning a category moves the item out of '
      'Uncategorized', (tester) async {
    await pump(tester, [item('Mercado'), item('Uber')]);
    expect(find.text('Uncategorized (2)'), findsOneWidget);

    await pump(tester, [item('Mercado', categoryId: 'food'), item('Uber')]);

    expect(find.text('Uncategorized (1)'), findsOneWidget);
    expect(find.text('Categorized (1)'), findsOneWidget);
  });

  testWidgets('IMP-013: a match counts as categorized', (tester) async {
    await pump(tester, [item('Enel', matchedId: 'bill'), item('Uber')]);

    expect(find.text('Uncategorized (1)'), findsOneWidget);
    expect(find.text('Categorized (1)'), findsOneWidget);
  });

  testWidgets('IMP-013: an empty section is not shown', (tester) async {
    await pump(tester, [item('Padaria', categoryId: 'food')]);

    expect(find.textContaining('Uncategorized'), findsNothing);
    expect(find.text('Categorized (1)'), findsOneWidget);
  });

  testWidgets('taps carry the original item index', (tester) async {
    final taps = <int>[];
    await pump(tester, [
      item('Padaria', categoryId: 'food'),
      item('Uber'),
    ], onTapCategory: taps.add);

    // "Uber" is rendered first (Uncategorized) but is item 1.
    await tester.tap(find.text('Select category'));
    expect(taps, [1]);
  });

  testWidgets('IMP-013: the list keeps already imported items out of the '
      'sections that need attention', (tester) async {
    await pump(tester, [
      item('Old', status: ImportReviewStatus.alreadyImported),
    ]);

    expect(find.textContaining('Uncategorized'), findsNothing);
    expect(find.text('Already imported (1)'), findsOneWidget);
  });
}
