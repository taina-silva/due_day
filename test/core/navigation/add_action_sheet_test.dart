import 'package:due_day/core/injection/injection_container.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/navigation/add_action_sheet.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_bloc.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_state.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_state.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_action_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_action_state.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../features/transactions/helpers/transaction_test_helpers.dart'
    show
        MockAccountLoadBloc,
        MockCategoryLoadBloc,
        MockTransactionActionBloc,
        MockTransactionFormBloc;

void main() {
  late MockAccountLoadBloc accountLoadBloc;
  late MockCategoryLoadBloc categoryLoadBloc;
  late MockTransactionActionBloc actionBloc;
  late MockTransactionFormBloc formBloc;

  setUp(() {
    formBloc = MockTransactionFormBloc();
    when(() => formBloc.state).thenReturn(const TransactionFormState());
    // The sheet creates its own form bloc from the service locator.
    sl.registerFactory<TransactionFormBloc>(() => formBloc);

    accountLoadBloc = MockAccountLoadBloc();
    categoryLoadBloc = MockCategoryLoadBloc();
    actionBloc = MockTransactionActionBloc();
    when(
      () => accountLoadBloc.state,
    ).thenReturn(const AccountLoaded(accounts: []));
    when(
      () => categoryLoadBloc.state,
    ).thenReturn(const CategoryLoaded(categories: []));
    when(() => actionBloc.state).thenReturn(TransactionActionInitial());
  });

  tearDown(() => sl.reset());

  testWidgets('NAV-002: Add manually opens the transaction form as a sheet', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // The test font is wider than the real one and overflows rows of the
    // existing transaction form; only the sheet itself is under test here.
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (!details.toString().contains('overflowed')) onError?.call(details);
    };
    addTearDown(() => FlutterError.onError = onError);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<AccountLoadBloc>.value(value: accountLoadBloc),
          BlocProvider<CategoryLoadBloc>.value(value: categoryLoadBloc),
          BlocProvider<TransactionActionBloc>.value(value: actionBloc),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showAddActionSheet(context),
                child: const Text('open'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Add manually'));
    await tester.pumpAndSettle();

    expect(find.text('Add Transaction'), findsOneWidget);
    expect(find.text('Import statement'), findsNothing);
  });
}
