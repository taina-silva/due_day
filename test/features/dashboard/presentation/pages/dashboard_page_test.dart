import 'package:bloc_test/bloc_test.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/utils/extensions/month_extension.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_state.dart';
import 'package:due_day/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:due_day/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:due_day/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:due_day/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:due_day/features/dashboard/presentation/pages/category_detail_page.dart';
import 'package:due_day/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:due_day/features/notifications/presentation/bloc/notifications_load_bloc.dart';
import 'package:due_day/features/notifications/presentation/bloc/notifications_load_event.dart';
import 'package:due_day/features/notifications/presentation/bloc/notifications_load_state.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_filter.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_load_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mocktail/mocktail.dart';

import '../../../transactions/helpers/transaction_test_helpers.dart'
    show MockCategoryLoadBloc;
import '../../helpers/dashboard_test_helpers.dart';

class MockDashboardBloc extends MockBloc<DashboardEvent, DashboardState>
    implements DashboardBloc {}

class MockTransactionLoadBloc
    extends MockBloc<TransactionLoadEvent, TransactionLoadState>
    implements TransactionLoadBloc {}

class MockNotificationsLoadBloc
    extends MockBloc<NotificationsLoadEvent, NotificationsLoadState>
    implements NotificationsLoadBloc {}

void main() {
  late MockDashboardBloc dashboardBloc;
  late MockCategoryLoadBloc categoryLoadBloc;
  late MockTransactionLoadBloc transactionLoadBloc;
  late MockNotificationsLoadBloc notificationsBloc;

  setUp(() {
    dashboardBloc = MockDashboardBloc();
    categoryLoadBloc = MockCategoryLoadBloc();
    transactionLoadBloc = MockTransactionLoadBloc();
    notificationsBloc = MockNotificationsLoadBloc();

    when(
      () => dashboardBloc.state,
    ).thenReturn(DashboardLoaded(tDashboardSummary));
    when(
      () => categoryLoadBloc.state,
    ).thenReturn(CategoryLoaded(categories: [tCategory1]));
    when(() => transactionLoadBloc.state).thenReturn(TransactionInitial());
    when(() => notificationsBloc.state).thenReturn(NotificationsInitial());
  });

  DashboardSummary summary({
    MonthKind kind = MonthKind.current,
    int uncategorizedCount = 0,
    List<CategorySpending>? categories,
    bool withDues = true,
    double? previousSpent = 40,
  }) => DashboardSummary(
    month: DateTime(2026, 7),
    monthKind: kind,
    spent: 50,
    previousSpent: previousSpent,
    income: 200,
    invested: 30,
    plannedPendingAmount: 100,
    plannedPendingCount: 1,
    uncategorizedCount: uncategorizedCount,
    spendingByCategory:
        categories ??
        const [CategorySpending(categoryId: 'cat-1', amount: 50, share: 1)],
    upcomingDues: withDues ? [tUnpaidExpenseTx] : const [],
  );

  // Records where the page sends the user.
  String? lastLocation;
  Object? lastExtra;

  Future<void> pump(WidgetTester tester, DashboardSummary value) async {
    when(() => dashboardBloc.state).thenReturn(DashboardLoaded(value));
    lastLocation = null;
    lastExtra = null;
    tester.view.physicalSize = const Size(390, 1500);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    GoRoute probe(String path) => GoRoute(
      path: path,
      builder: (_, state) {
        lastLocation = state.uri.toString();
        lastExtra = state.extra;
        return Scaffold(body: Text('went to $path'));
      },
    );

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<DashboardBloc>.value(value: dashboardBloc),
          BlocProvider<CategoryLoadBloc>.value(value: categoryLoadBloc),
          BlocProvider<TransactionLoadBloc>.value(value: transactionLoadBloc),
          BlocProvider<NotificationsLoadBloc>.value(value: notificationsBloc),
        ],
        child: MaterialApp.router(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          routerConfig: GoRouter(
            routes: [
              GoRoute(path: '/', builder: (_, _) => const DashboardPage()),
              probe('/transactions'),
              probe('/schedule'),
              probe('/settings/categories'),
              probe('/dashboard/category'),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  group('DSH-008: Home by month kind', () {
    testWidgets('DSH-008: the current month shows every section', (
      tester,
    ) async {
      await pump(tester, summary());

      expect(find.text('July 2026'), findsOneWidget);
      expect(find.text('Spent in July'), findsOneWidget);
      expect(find.text('Incomes'), findsOneWidget);
      expect(find.text('Invested'), findsOneWidget);
      expect(find.textContaining('Planned by month end'), findsOneWidget);
      expect(find.text('Category Spending'), findsOneWidget);
      expect(find.text('Manage categories'), findsOneWidget);
      expect(find.text('Upcoming Dues'), findsOneWidget);
      expect(find.text('See All'), findsOneWidget);
    });

    testWidgets('DSH-008: a past month has no Planned and no dues', (
      tester,
    ) async {
      await pump(tester, summary(kind: MonthKind.past));

      expect(find.text('Spent in July'), findsOneWidget);
      expect(find.text('Incomes'), findsOneWidget);
      expect(find.textContaining('Planned by month end'), findsNothing);
      expect(find.text('Upcoming Dues'), findsNothing);
    });

    testWidgets('DSH-008: a future month shows only the selector and Planned', (
      tester,
    ) async {
      await pump(tester, summary(kind: MonthKind.future));

      expect(find.text('July 2026'), findsOneWidget);
      expect(find.textContaining('Planned by month end'), findsOneWidget);
      expect(find.textContaining('Spent in'), findsNothing);
      expect(find.text('Incomes'), findsNothing);
      expect(find.text('Category Spending'), findsNothing);
      expect(find.text('Upcoming Dues'), findsNothing);
    });
  });

  group('DSH-009 / DSH-010 texts', () {
    testWidgets('DSH-009: shows the rounded change vs the previous month', (
      tester,
    ) async {
      await pump(tester, summary());

      expect(find.text('↑ 25% vs June'), findsOneWidget);
    });

    testWidgets('DSH-009: no comparison without previous spending', (
      tester,
    ) async {
      await pump(tester, summary(previousSpent: null));

      expect(find.textContaining('vs June'), findsNothing);
    });

    testWidgets('DSH-009: a drop shows the down arrow', (tester) async {
      await pump(tester, summary(previousSpent: 200));

      expect(find.text('↓ 75% vs June'), findsOneWidget);
    });

    testWidgets('DSH-010: Planned lists the pending bills', (tester) async {
      await pump(tester, summary());

      expect(
        find.text('Planned by month end: \$150.00 (+ \$100.00 in 1 bill)'),
        findsOneWidget,
      );
    });
  });

  group('DSH-012: uncategorized warning', () {
    testWidgets('DSH-012: hidden when nothing is uncategorized', (
      tester,
    ) async {
      await pump(tester, summary());

      expect(find.textContaining('uncategorized'), findsNothing);
    });

    testWidgets('DSH-012: tapping it opens Transactions with the preset', (
      tester,
    ) async {
      await pump(tester, summary(uncategorizedCount: 8));

      await tester.tap(find.text('8 uncategorized'));
      await tester.pumpAndSettle();

      expect(lastLocation, '/transactions');
      expect(
        lastExtra,
        TransactionFilter(
          month: DateTime(2026, 7),
          uncategorizedOnly: true,
          type: TransactionType.expense,
        ),
      );
    });
  });

  group('DSH-013 / DSH-014 / DSH-015 navigation', () {
    testWidgets('DSH-013: every group is listed with its share', (
      tester,
    ) async {
      await pump(
        tester,
        summary(
          categories: const [
            CategorySpending(categoryId: 'cat-1', amount: 25, share: 0.25),
            CategorySpending(categoryId: null, amount: 75, share: 0.75),
          ].reversed.toList(),
        ),
      );

      expect(find.text('Uncategorized'), findsOneWidget);
      expect(find.text('75%'), findsOneWidget);
      expect(find.text('25%'), findsOneWidget);
      expect(find.text('Food'), findsOneWidget);
    });

    testWidgets('DSH-014: tapping a row opens the category detail', (
      tester,
    ) async {
      await pump(tester, summary());

      await tester.tap(find.text('Food'));
      await tester.pumpAndSettle();

      expect(lastLocation, '/dashboard/category');
      final args = lastExtra as CategoryDetailArgs;
      expect(args.categoryId, 'cat-1');
      expect(args.month, DateTime(2026, 7));
    });

    testWidgets('DSH-013: Manage categories opens Settings › Categories', (
      tester,
    ) async {
      await pump(tester, summary());

      await tester.tap(find.text('Manage categories'));
      await tester.pumpAndSettle();

      expect(lastLocation, '/settings/categories');
    });

    testWidgets('DSH-015: See all opens the Schedule tab', (tester) async {
      await pump(tester, summary());

      await tester.tap(find.text('See All'));
      await tester.pumpAndSettle();

      expect(lastLocation, '/schedule');
    });

    testWidgets('DSH-015: an empty list says nothing is due', (tester) async {
      await pump(tester, summary(withDues: false));

      expect(find.text('Nothing due in the next 10 days'), findsOneWidget);
    });

    testWidgets('DSH-015: a due shows its description and status', (
      tester,
    ) async {
      await pump(tester, summary());

      expect(find.text('Electricity bill'), findsOneWidget);
      // The fixture's due date (2026-07-15) is long past.
      expect(find.text('Overdue'), findsOneWidget);
    });
  });

  group('DSH-016: nothing else on Home', () {
    testWidgets('DSH-016: no insight, greeting, account filter, or balance', (
      tester,
    ) async {
      await pump(tester, summary());

      expect(find.text('Financial Insights'), findsNothing);
      expect(find.textContaining('Hello'), findsNothing);
      expect(find.byIcon(Icons.filter_list_rounded), findsNothing);
      expect(find.byIcon(Icons.person), findsNothing);
      expect(
        find.textContaining(RegExp('balance', caseSensitive: false)),
        findsNothing,
      );
    });

    testWidgets('NAV-003: the bell is the only app bar action', (tester) async {
      await pump(tester, summary());

      expect(find.byIcon(Icons.notifications_none_rounded), findsOneWidget);
    });
  });

  testWidgets('DSH-001: the header shows month and year and steps months', (
    tester,
  ) async {
    await pump(tester, summary());

    await tester.tap(find.byTooltip('Previous month'));
    verify(
      () => dashboardBloc.add(DashboardMonthChanged(DateTime(2026, 6))),
    ).called(1);

    await tester.tap(find.byTooltip('Next month'));
    verify(
      () => dashboardBloc.add(DashboardMonthChanged(DateTime(2026, 8))),
    ).called(1);
  });
}
