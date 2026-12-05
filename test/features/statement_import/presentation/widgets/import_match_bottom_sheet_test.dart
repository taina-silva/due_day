import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/features/statement_import/presentation/widgets/import_match_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../transactions/helpers/transaction_test_helpers.dart';

void main() {
  final first = tScheduled('first', DateTime(2026, 9, 8), 39.90);
  final second = tScheduled('second', DateTime(2026, 9, 9), 39.90);

  /// Opens the sheet and returns what the user picked.
  Future<ImportMatchSelection?> open(
    WidgetTester tester,
    Future<void> Function() interact, {
    String? selectedId = 'first',
  }) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    ImportMatchSelection? result;
    var closed = false;
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () async {
                result = await showModalBottomSheet<ImportMatchSelection>(
                  context: context,
                  builder: (_) => ImportMatchBottomSheet(
                    candidates: [first, second],
                    selectedId: selectedId,
                  ),
                );
                closed = true;
              },
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await interact();
    await tester.pumpAndSettle();
    expect(
      closed || find.byType(ImportMatchBottomSheet).evaluate().isEmpty,
      isTrue,
    );
    return result;
  }

  testWidgets('IMP-016: lists every candidate and "Not this one"', (
    tester,
  ) async {
    await open(tester, () async {
      expect(find.text('Which scheduled bill does this pay?'), findsOneWidget);
      expect(find.byKey(const Key('import_match_first')), findsOneWidget);
      expect(find.byKey(const Key('import_match_second')), findsOneWidget);
      expect(find.text('Not this one'), findsOneWidget);
      // Amount and due date of a candidate.
      expect(find.text(r'$39.90 · 9/9/2026'), findsOneWidget);
      await tester.tapAt(const Offset(5, 5)); // dismiss
    });
  });

  testWidgets('IMP-016: picking the second candidate returns it', (
    tester,
  ) async {
    final result = await open(tester, () async {
      await tester.tap(find.byKey(const Key('import_match_second')));
    });

    expect(result?.candidate?.id, 'second');
  });

  testWidgets('IMP-016: "Not this one" returns no candidate', (tester) async {
    final result = await open(tester, () async {
      await tester.tap(find.byKey(const Key('import_match_none')));
    });

    expect(result, isNotNull);
    expect(result!.candidate, isNull);
  });

  testWidgets('dismissing the sheet changes nothing', (tester) async {
    final result = await open(tester, () async {
      await tester.tapAt(const Offset(5, 5));
    });

    expect(result, isNull);
  });

  testWidgets('the linked candidate shows as selected', (tester) async {
    await open(tester, () async {
      final selected = tester.widget<ListTile>(
        find.byKey(const Key('import_match_first')),
      );
      expect((selected.leading! as Icon).icon, Icons.radio_button_checked);
      final other = tester.widget<ListTile>(
        find.byKey(const Key('import_match_second')),
      );
      expect((other.leading! as Icon).icon, Icons.radio_button_unchecked);
      await tester.tapAt(const Offset(5, 5));
    });
  });
}
