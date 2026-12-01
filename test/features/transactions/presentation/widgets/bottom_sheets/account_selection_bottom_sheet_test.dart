import 'dart:async';

import 'package:due_day/core/design_system/components/buttons/app_text_button.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/features/accounts/domain/entities/account_category.dart';
import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_action_bloc.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_action_event.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_action_state.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_bloc.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_state.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_state.dart';
import 'package:due_day/features/statement_import/domain/entities/statement_format.dart';
import 'package:due_day/features/transactions/presentation/widgets/bottom_sheets/account_selection_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../accounts/helpers/account_test_helpers.dart' as accounts;
import '../../../../auth/helpers/auth_test_helpers.dart' show MockAuthBloc;
import '../../../helpers/transaction_test_helpers.dart';

void main() {
  late MockAccountLoadBloc accountLoadBloc;

  final checking = AccountEntity(
    id: 'acc-checking',
    userId: 'user-1',
    name: 'Nubank',
    category: AccountCategory.checking,
    createdAt: DateTime(2026),
  );
  final card = AccountEntity(
    id: 'acc-card',
    userId: 'user-1',
    name: 'Nubank card',
    category: AccountCategory.creditCard,
    dueDay: 10,
    createdAt: DateTime(2026),
  );

  setUp(() {
    accountLoadBloc = MockAccountLoadBloc();
    when(
      () => accountLoadBloc.state,
    ).thenReturn(AccountLoaded(accounts: [checking, card]));
  });

  Future<void> pump(WidgetTester tester, AccountCategory? preferred) =>
      tester.pumpWidget(
        BlocProvider<AccountLoadBloc>.value(
          value: accountLoadBloc,
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Scaffold(
              body: AccountSelectionBottomSheet(preferredType: preferred),
            ),
          ),
        ),
      );

  double topOf(WidgetTester tester, String text) =>
      tester.getTopLeft(find.text(text)).dy;

  testWidgets('IMP-004: card bill → "Nubank card" is listed first', (
    tester,
  ) async {
    await pump(tester, StatementFormat.cardBillCsv.matchingAccountType);

    expect(topOf(tester, 'Nubank card'), lessThan(topOf(tester, 'Nubank')));
  });

  testWidgets('IMP-004: checking statement → checking first; others stay '
      'selectable', (tester) async {
    await pump(tester, StatementFormat.nubankOfx.matchingAccountType);

    expect(topOf(tester, 'Nubank'), lessThan(topOf(tester, 'Nubank card')));
    expect(find.text('Nubank card'), findsOneWidget);
  });

  test('IMP-004: matching account types', () {
    expect(
      StatementFormat.nubankOfx.matchingAccountType,
      AccountCategory.checking,
    );
    expect(
      StatementFormat.checkingCsv.matchingAccountType,
      AccountCategory.checking,
    );
    expect(
      StatementFormat.cardBillCsv.matchingAccountType,
      AccountCategory.creditCard,
    );
  });

  group('IMP-018: "+ New account"', () {
    late accounts.MockAccountActionBloc actionBloc;
    late MockAuthBloc authBloc;
    late StreamController<AccountActionState> actionStates;

    setUpAll(() async {
      registerFallbackValue(AddAccountEvent(checking));
      // The account form's buttons are sized for the real "Sofia Sans";
      // the test fallback font is wider and trips a false overflow.
      final fontLoader = FontLoader('Sofia Sans')
        ..addFont(rootBundle.load('assets/fonts/SofiaSans-Bold.ttf'));
      await fontLoader.load();
    });

    setUp(() {
      actionBloc = accounts.MockAccountActionBloc();
      authBloc = MockAuthBloc();
      actionStates = StreamController<AccountActionState>.broadcast();
      addTearDown(actionStates.close);
      when(() => actionBloc.state).thenReturn(AccountActionInitial());
      when(() => actionBloc.stream).thenAnswer((_) => actionStates.stream);
      when(
        () => authBloc.state,
      ).thenReturn(AuthAuthenticated(user: tUserEntity));
    });

    /// Opens the picker the way the import page does and returns what it
    /// resolves to.
    Future<Future<AccountEntity?>> openPicker(
      WidgetTester tester, {
      List<AccountEntity> existing = const [],
      AccountCategory? preferred,
    }) async {
      tester.view.physicalSize = const Size(390, 1200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      when(
        () => accountLoadBloc.state,
      ).thenReturn(AccountLoaded(accounts: existing));

      late Future<AccountEntity?> result;
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountLoadBloc>.value(value: accountLoadBloc),
            BlocProvider<AccountActionBloc>.value(value: actionBloc),
            BlocProvider<AuthBloc>.value(value: authBloc),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            locale: const Locale('en'),
            home: Builder(
              builder: (context) => Scaffold(
                body: TextButton(
                  onPressed: () {
                    result = showModalBottomSheet<AccountEntity>(
                      context: context,
                      isScrollControlled: true,
                      builder: (_) => AccountSelectionBottomSheet(
                        preferredType: preferred,
                        allowCreate: true,
                      ),
                    );
                  },
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      return result;
    }

    testWidgets('is shown at the end of the list only when allowed', (
      tester,
    ) async {
      await pump(tester, null);
      expect(find.text('+ New account'), findsNothing);

      await openPicker(tester, existing: [checking, card]);

      expect(find.text('+ New account'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('+ New account')).dy,
        greaterThan(tester.getTopLeft(find.text('Nubank card')).dy),
      );
    });

    testWidgets('a user with no accounts can still create one', (tester) async {
      await openPicker(tester);

      expect(find.text('+ New account'), findsOneWidget);
    });

    testWidgets('first import ever: saving selects the new account', (
      tester,
    ) async {
      final result = await openPicker(
        tester,
        preferred: AccountCategory.creditCard,
      );

      await tester.tap(find.text('+ New account'));
      await tester.pumpAndSettle();

      // The type matching the file is preselected.
      expect(find.text('Credit Card'), findsWidgets);

      await tester.enterText(find.byType(TextFormField).first, 'Nubank card');
      await tester.enterText(find.byType(TextFormField).last, '7');
      await tester.tap(
        find.widgetWithText(AppTextButtonPrimary, 'Save Account'),
      );
      await tester.pump();

      final added =
          verify(() => actionBloc.add(captureAny())).captured.single as dynamic;
      expect(added.account.name, 'Nubank card');
      expect(added.account.category, AccountCategory.creditCard);
      expect(added.account.dueDay, 7);
      expect(added.account.userId, tUserEntity.uid);

      actionStates.add(AccountActionSuccess());
      await tester.pumpAndSettle();

      final created = await result;
      expect(created?.name, 'Nubank card');
      expect(created?.id, added.account.id);
    });

    testWidgets('cancelling returns to the picker', (tester) async {
      await openPicker(tester, existing: [checking]);

      await tester.tap(find.text('+ New account'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(AppTextButtonSecondary, 'Cancel'));
      await tester.pumpAndSettle();

      expect(find.byType(AccountSelectionBottomSheet), findsOneWidget);
      expect(find.text('Nubank'), findsOneWidget);
      verifyNever(() => actionBloc.add(any()));
    });

    testWidgets('a failed save does not select a phantom account', (
      tester,
    ) async {
      final result = await openPicker(tester, existing: [checking]);
      var resolved = false;
      result.then((_) => resolved = true);

      await tester.tap(find.text('+ New account'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, 'Wallet');
      await tester.tap(
        find.widgetWithText(AppTextButtonPrimary, 'Save Account'),
      );
      await tester.pump();

      // The user gives up after the save failed.
      await tester.tap(find.widgetWithText(AppTextButtonSecondary, 'Cancel'));
      await tester.pumpAndSettle();

      expect(resolved, isFalse);
      expect(find.byType(AccountSelectionBottomSheet), findsOneWidget);
    });
  });
}
