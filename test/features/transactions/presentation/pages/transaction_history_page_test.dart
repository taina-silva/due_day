import 'package:due_day/core/injection/injection_container.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_bloc.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_state.dart';
import 'package:due_day/features/categories/domain/usecases/category_usecases.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_state.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_filter.dart';
import 'package:due_day/features/transactions/domain/usecases/filter_transactions.dart';
import 'package:due_day/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_history_bloc.dart';
import 'package:due_day/features/transactions/presentation/pages/transaction_history_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../dashboard/helpers/dashboard_domain_helpers.dart';
import '../../helpers/transaction_test_helpers.dart'
    show MockAccountLoadBloc, MockCategoryLoadBloc;

class _MockGetTransactions extends Mock implements GetTransactions {}

class _MockGetCategories extends Mock implements GetCategories {}

void main() {
  late _MockGetTransactions getTransactions;
  late _MockGetCategories getCategories;
  late MockAccountLoadBloc accountLoadBloc;
  late MockCategoryLoadBloc categoryLoadBloc;

  final now = DateTime.now();
  final bakery = testTx(
    type: TransactionType.expense,
    amount: 10,
    categoryId: testFood.id,
    paidDate: DateTime(now.year, now.month, 2),
    notes: 'Compra - PADARIA SÃO JOÃO',
  );
  final uber = testTx(
    type: TransactionType.expense,
    amount: 20,
    paidDate: DateTime(now.year, now.month, 3),
    notes: 'Uber trip',
  );
  final old = testTx(
    type: TransactionType.expense,
    amount: 30,
    categoryId: testFood.id,
    paidDate: DateTime(now.year - 1, 3, 3),
    notes: 'Padaria antiga',
  );

  setUp(() async {
    await sl.reset();
    getTransactions = _MockGetTransactions();
    getCategories = _MockGetCategories();
    accountLoadBloc = MockAccountLoadBloc();
    categoryLoadBloc = MockCategoryLoadBloc();

    when(
      () => getTransactions(),
    ).thenAnswer((_) => Stream.value(Right([bakery, uber, old])));
    when(
      () => getCategories(),
    ).thenAnswer((_) => Stream.value(Right(testCategories)));
    when(
      () => accountLoadBloc.state,
    ).thenReturn(const AccountLoaded(accounts: []));
    when(
      () => categoryLoadBloc.state,
    ).thenReturn(CategoryLoaded(categories: testCategories));

    sl.registerFactory(
      () => TransactionHistoryBloc(
        getTransactions: getTransactions,
        getCategories: getCategories,
        filterTransactions: FilterTransactions(),
      ),
    );
  });

  tearDown(() => sl.reset());

  Future<void> pump(WidgetTester tester, {TransactionFilter? preset}) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AccountLoadBloc>.value(value: accountLoadBloc),
          BlocProvider<CategoryLoadBloc>.value(value: categoryLoadBloc),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: TransactionHistoryPage(presetFilter: preset),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('TRX-005: opens on the current month only', (tester) async {
    await pump(tester);

    expect(find.text('Compra - PADARIA SÃO JOÃO'), findsOneWidget);
    expect(find.text('Uber trip'), findsOneWidget);
    expect(find.text('Padaria antiga'), findsNothing);
    expect(find.text('Clear filters'), findsNothing);
  });

  testWidgets('TRX-006: All months lists older transactions too', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.text('All months'));
    await tester.pumpAndSettle();

    expect(find.text('Padaria antiga'), findsOneWidget);
    expect(find.text('Clear filters'), findsOneWidget);
  });

  testWidgets('TRX-006: the type chips narrow the list', (tester) async {
    await pump(tester);

    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();

    expect(find.text('No transactions found.'), findsOneWidget);
  });

  testWidgets('TRX-007: search ignores accents and case after the debounce', (
    tester,
  ) async {
    await pump(tester);

    await tester.enterText(find.byType(TextField), 'padaria sao');
    await tester.pump(TransactionHistoryBloc.searchDebounce);
    await tester.pumpAndSettle();

    expect(find.text('Compra - PADARIA SÃO JOÃO'), findsOneWidget);
    expect(find.text('Uber trip'), findsNothing);
  });

  testWidgets('TRX-007: no match shows the empty state and clearing resets', (
    tester,
  ) async {
    await pump(tester);

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(TransactionHistoryBloc.searchDebounce);
    await tester.pumpAndSettle();

    expect(find.text('No transactions found.'), findsOneWidget);

    await tester.tap(find.text('Clear filters').last);
    await tester.pumpAndSettle();

    expect(find.text('Uber trip'), findsOneWidget);
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      isEmpty,
    );
  });

  testWidgets('DSH-012: a preset opens already filtered to Uncategorized', (
    tester,
  ) async {
    await pump(
      tester,
      preset: TransactionFilter(
        month: DateTime(now.year, now.month),
        uncategorizedOnly: true,
      ),
    );

    expect(find.text('Uber trip'), findsOneWidget);
    expect(find.text('Compra - PADARIA SÃO JOÃO'), findsNothing);
    expect(find.text('Clear filters'), findsOneWidget);
  });

  testWidgets('TRX-006: the category sheet offers All and Uncategorized', (
    tester,
  ) async {
    await pump(tester);

    await tester.ensureVisible(find.text('Category'));
    await tester.tap(find.text('Category'));
    await tester.pumpAndSettle();

    expect(find.text('All categories'), findsOneWidget);
    expect(find.text('Uncategorized'), findsOneWidget);

    await tester.tap(find.text('Uncategorized'));
    await tester.pumpAndSettle();

    expect(find.text('Uber trip'), findsOneWidget);
    expect(find.text('Compra - PADARIA SÃO JOÃO'), findsNothing);
  });
}
