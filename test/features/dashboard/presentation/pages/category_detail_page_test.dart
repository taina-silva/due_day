import 'package:due_day/core/injection/injection_container.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_state.dart';
import 'package:due_day/features/dashboard/domain/usecases/get_category_detail.dart';
import 'package:due_day/features/dashboard/presentation/bloc/category_detail_bloc.dart';
import 'package:due_day/features/dashboard/presentation/pages/category_detail_page.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../transactions/helpers/transaction_test_helpers.dart'
    show MockCategoryLoadBloc;
import '../../helpers/dashboard_domain_helpers.dart';
import '../../helpers/dashboard_test_helpers.dart';

void main() {
  late MockGetTransactions getTransactions;
  late MockGetCategories getCategories;
  late MockCategoryLoadBloc categoryLoadBloc;

  final september = DateTime(2026, 9);

  TransactionEntity spend(double amount, DateTime date, String? categoryId) =>
      testTx(
        type: TransactionType.expense,
        amount: amount,
        categoryId: categoryId,
        paidDate: date,
        notes: 'Item $amount',
      );

  setUp(() async {
    await sl.reset();
    getTransactions = MockGetTransactions();
    getCategories = MockGetCategories();
    categoryLoadBloc = MockCategoryLoadBloc();

    when(() => getTransactions()).thenAnswer(
      (_) => Stream.value(
        Right([
          spend(800, DateTime(2026, 9, 3), testFood.id),
          spend(1000, DateTime(2026, 8, 3), testFood.id),
          spend(30, DateTime(2026, 9, 4), null),
        ]),
      ),
    );
    when(
      () => getCategories(),
    ).thenAnswer((_) => Stream.value(Right(testCategories)));
    when(
      () => categoryLoadBloc.state,
    ).thenReturn(CategoryLoaded(categories: testCategories));

    sl.registerFactory(
      () => CategoryDetailBloc(
        getCategoryDetail: GetCategoryDetail(),
        getTransactions: getTransactions,
        getCategories: getCategories,
        now: () => DateTime(2026, 10, 6),
      ),
    );
  });

  tearDown(() => sl.reset());

  Future<void> pump(WidgetTester tester, String? categoryId) async {
    tester.view.physicalSize = const Size(390, 1200);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      BlocProvider<CategoryLoadBloc>.value(
        value: categoryLoadBloc,
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: CategoryDetailPage(
            args: CategoryDetailArgs(month: september, categoryId: categoryId),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('DSH-014: shows total, comparison, and the transactions', (
    tester,
  ) async {
    await pump(tester, testFood.id);

    expect(find.text('Spent in September'), findsOneWidget);
    expect(find.text('\$800.00'), findsWidgets);
    expect(find.text('↓ 20% vs August'), findsOneWidget);
    expect(find.text('Item 800.0'), findsOneWidget);
    expect(find.byTooltip('Edit category'), findsOneWidget);
  });

  testWidgets('DSH-014: the Uncategorized group has no Edit action', (
    tester,
  ) async {
    await pump(tester, null);

    expect(find.text('Uncategorized'), findsOneWidget);
    expect(find.text('Item 30.0'), findsOneWidget);
    expect(find.byTooltip('Edit category'), findsNothing);
  });
}
