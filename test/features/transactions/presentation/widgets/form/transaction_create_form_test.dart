import 'dart:async';

import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/features/accounts/domain/entities/account_category.dart';
import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_bloc.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_state.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_state.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_state.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_action_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_action_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_action_state.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_form_state.dart';
import 'package:due_day/features/transactions/presentation/widgets/form/transaction_amount_input.dart';
import 'package:due_day/features/transactions/presentation/widgets/form/transaction_create_form.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../auth/helpers/auth_test_helpers.dart' show MockAuthBloc;
import '../../../helpers/transaction_test_helpers.dart';

class FakeTransactionActionEvent extends Fake
    implements TransactionActionEvent {}

class FakeTransactionFormEvent extends Fake implements TransactionFormEvent {}

void main() {
  late MockTransactionActionBloc actionBloc;
  late MockAccountLoadBloc accountBloc;
  late MockCategoryLoadBloc categoryBloc;
  late MockTransactionFormBloc formBloc;
  late MockAuthBloc authBloc;
  late StreamController<TransactionActionState> actionStates;
  late StreamController<TransactionFormState> formStates;
  late TransactionFormState formState;
  var saved = 0;

  final groceries = tCategoryExpense;
  final leisure = CategoryEntity(
    id: 'leisure',
    userId: 'user-1',
    name: 'Leisure',
    icon: 'movie',
    color: '0xFF2196F3',
    createdAt: tDateTime,
  );
  final nubank = AccountEntity(
    id: 'acc-nubank',
    userId: 'user-1',
    name: 'Nubank card',
    category: AccountCategory.creditCard,
    dueDay: 7,
    createdAt: tDateTime,
  );

  setUpAll(() {
    registerFallbackValue(FakeTransactionActionEvent());
    registerFallbackValue(FakeTransactionFormEvent());
  });

  setUp(() {
    saved = 0;
    actionBloc = MockTransactionActionBloc();
    accountBloc = MockAccountLoadBloc();
    categoryBloc = MockCategoryLoadBloc();
    formBloc = MockTransactionFormBloc();
    authBloc = MockAuthBloc();
    actionStates = StreamController<TransactionActionState>.broadcast();
    formStates = StreamController<TransactionFormState>.broadcast();
    formState = const TransactionFormState();

    when(() => actionBloc.state).thenReturn(TransactionActionInitial());
    when(() => actionBloc.stream).thenAnswer((_) => actionStates.stream);
    when(
      () => accountBloc.state,
    ).thenReturn(AccountLoaded(accounts: [tAccountEntity, nubank]));
    when(() => accountBloc.stream).thenAnswer((_) => const Stream.empty());
    when(
      () => categoryBloc.state,
    ).thenReturn(CategoryLoaded(categories: [groceries, leisure]));
    when(() => categoryBloc.stream).thenAnswer((_) => const Stream.empty());
    when(() => formBloc.state).thenAnswer((_) => formState);
    when(() => formBloc.stream).thenAnswer((_) => formStates.stream);
    when(() => authBloc.state).thenReturn(AuthAuthenticated(user: tUserEntity));
    when(() => authBloc.stream).thenAnswer((_) => const Stream.empty());
  });

  tearDown(() async {
    await actionStates.close();
    await formStates.close();
  });

  Future<void> pump(
    WidgetTester tester, {
    TransactionEntity? transaction,
  }) async {
    tester.view.physicalSize = const Size(390, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    // The test font is wider than the real one; layout overflow is not what
    // these tests check.
    final onError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (!details.toString().contains('overflowed')) onError?.call(details);
    };
    addTearDown(() => FlutterError.onError = onError);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<TransactionActionBloc>.value(value: actionBloc),
          BlocProvider<AccountLoadBloc>.value(value: accountBloc),
          BlocProvider<CategoryLoadBloc>.value(value: categoryBloc),
          BlocProvider<TransactionFormBloc>.value(value: formBloc),
          BlocProvider<AuthBloc>.value(value: authBloc),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          locale: const Locale('en'),
          home: Scaffold(
            body: TransactionCreateForm(
              transaction: transaction,
              onSave: () => saved++,
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder amountField() => find.descendant(
    of: find.byType(TransactionAmountInput),
    matching: find.byType(TextField),
  );

  Finder descriptionField() =>
      find.widgetWithText(TextFormField, 'DESCRIPTION');

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  Future<void> enterAmount(WidgetTester tester, String digits) async {
    await tester.enterText(amountField(), digits);
    await tester.pump();
  }

  Future<void> enterDescription(WidgetTester tester, String text) async {
    await tester.enterText(descriptionField(), text);
    await tester.pump();
  }

  Future<void> save(WidgetTester tester) =>
      tapVisible(tester, find.text('Save Transaction'));

  TransactionEntity savedTransaction() {
    final event =
        verify(() => actionBloc.add(captureAny())).captured.single
            as AddTransactionEvent;
    return event.transaction;
  }

  Future<void> pickFromSheet(
    WidgetTester tester,
    String field,
    String item,
  ) async {
    await tapVisible(tester, find.text(field));
    await tester.tap(find.text(item).last);
    await tester.pumpAndSettle();
  }

  group('TRX-008: fields and order', () {
    testWidgets('TRX-008: the fields come in the specified order', (
      tester,
    ) async {
      await pump(tester);

      double top(String text) => tester.getTopLeft(find.text(text).first).dy;
      final order = [
        top('EXPENSE'),
        tester.getTopLeft(amountField()).dy,
        top('DESCRIPTION'),
        top('CATEGORY'),
        top('ACCOUNT'),
        top('TRANSACTION DATE'),
        top('PAYMENT STATUS'),
        top('REPEAT'),
        top('More options'),
      ];

      expect(order, orderedEquals([...order]..sort()));
      expect(order.toSet(), hasLength(order.length));
      expect(find.text('INCOME'), findsOneWidget);
    });

    testWidgets('TRX-008: repeat offers three choices, none selected', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text("Doesn't repeat"), findsOneWidget);
      expect(find.text('Monthly'), findsOneWidget);
      expect(find.text('Yearly'), findsOneWidget);
      expect(find.text('WEEKLY'), findsNothing);
      expect(find.text('BI-WEEKLY'), findsNothing);
    });

    testWidgets('TRX-008: notes sit under a collapsed "More options"', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('NOTES & REMINDERS'), findsNothing);

      await tapVisible(tester, find.text('More options'));

      expect(find.text('NOTES & REMINDERS'), findsOneWidget);
    });

    testWidgets('TRX-008: the amount is focused when a new form opens', (
      tester,
    ) async {
      await pump(tester);

      final field = tester.widget<TextField>(amountField());
      expect(field.focusNode!.hasFocus, isTrue);
      expect(field.keyboardType, TextInputType.number);
    });

    testWidgets('TRX-008: quick expense saves a paid expense dated today', (
      tester,
    ) async {
      await pump(tester);

      await enterAmount(tester, '2590');
      await enterDescription(tester, 'Bakery');
      await save(tester);

      final tx = savedTransaction();
      final today = DateTime.now();
      expect(tx.type, TransactionType.expense);
      expect(tx.amount, 25.90);
      expect(tx.description, 'Bakery');
      expect(tx.paid, isTrue);
      expect(tx.dueDate!.day, today.day);
      expect(tx.paidDate, tx.dueDate);
      expect(tx.isRecurring, isFalse);
      expect(tx.frequency, TransactionFrequency.none);
      expect(tx.notes, isNull);
      expect(tx.userId, 'user-1');
    });

    testWidgets(
      'TRX-008: a missing description shows an error and saves nothing',
      (tester) async {
        await pump(tester);

        await enterAmount(tester, '2590');
        await save(tester);

        expect(find.text('Enter a description'), findsOneWidget);
        verifyNever(() => actionBloc.add(any()));
      },
    );

    testWidgets('TRX-008: a blank description is not accepted', (tester) async {
      await pump(tester);

      await enterAmount(tester, '2590');
      await enterDescription(tester, '   ');
      await save(tester);

      expect(find.text('Enter a description'), findsOneWidget);
      verifyNever(() => actionBloc.add(any()));
    });

    testWidgets('TRX-008: a missing amount shows an error and saves nothing', (
      tester,
    ) async {
      await pump(tester);

      await enterDescription(tester, 'Bakery');
      await save(tester);

      expect(find.text('Enter an amount'), findsOneWidget);
      verifyNever(() => actionBloc.add(any()));
    });

    testWidgets(
      'TRX-008: switching to income stores the account as accountTo',
      (tester) async {
        await pump(tester);

        await tapVisible(tester, find.text('INCOME'));
        await pickFromSheet(tester, 'Select Account', 'Checking Account');
        await enterAmount(tester, '100000');
        await enterDescription(tester, 'Salary');
        await save(tester);

        final tx = savedTransaction();
        expect(tx.type, TransactionType.income);
        expect(tx.accountTo, 'acc-1');
        expect(tx.accountFrom, isNull);
      },
    );

    testWidgets('TRX-008: an expense stores the account as accountFrom', (
      tester,
    ) async {
      await pump(tester);

      await pickFromSheet(tester, 'Select Account', 'Checking Account');
      await enterAmount(tester, '2590');
      await enterDescription(tester, 'Bakery');
      await save(tester);

      final tx = savedTransaction();
      expect(tx.accountFrom, 'acc-1');
      expect(tx.accountTo, isNull);
    });
  });

  group('TRX-009: category suggested from the description', () {
    testWidgets('TRX-009: finishing the description asks for a suggestion', (
      tester,
    ) async {
      await pump(tester);

      await tester.enterText(descriptionField(), 'Padaria São João');
      await tester.testTextInput.receiveAction(TextInputAction.next);
      await tester.pumpAndSettle();

      final event =
          verify(() => formBloc.add(captureAny())).captured.last
              as TransactionFormDescriptionCommitted;
      expect(event.description, 'Padaria São João');
      expect(event.type, TransactionType.expense);
    });

    testWidgets('TRX-009: a suggestion fills the empty category', (
      tester,
    ) async {
      await pump(tester);

      formState = const TransactionFormState(
        suggestedCategoryId: 'category-1',
        suggestionRevision: 1,
      );
      formStates.add(formState);
      await tester.pumpAndSettle();

      expect(find.text('Groceries'), findsOneWidget);
    });

    testWidgets('TRX-009: a category picked by hand is kept', (tester) async {
      await pump(tester);

      await pickFromSheet(tester, 'Select Category', 'Leisure');
      formState = const TransactionFormState(
        suggestedCategoryId: 'category-1',
        suggestionRevision: 1,
      );
      formStates.add(formState);
      await tester.pumpAndSettle();

      expect(find.text('Leisure'), findsOneWidget);
      expect(find.text('Groceries'), findsNothing);
    });

    testWidgets('TRX-009: no suggestion leaves the category empty', (
      tester,
    ) async {
      await pump(tester);

      expect(find.text('Select Category'), findsOneWidget);
    });
  });

  group('TRX-010: Paid follows the date', () {
    Future<void> pickDateNextMonth(WidgetTester tester) async {
      await tapVisible(tester, find.byIcon(Icons.calendar_today_rounded));
      await tester.tap(find.byTooltip('Next month'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('15'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    }

    bool paidSwitch(WidgetTester tester) =>
        tester.widget<Switch>(find.byType(Switch)).value;

    testWidgets('TRX-010: a new form starts paid for today', (tester) async {
      await pump(tester);

      expect(paidSwitch(tester), isTrue);
    });

    testWidgets(
      'TRX-010: a future date turns Paid off and saves a scheduled bill',
      (tester) async {
        await pump(tester);

        await pickDateNextMonth(tester);
        expect(paidSwitch(tester), isFalse);

        await enterAmount(tester, '18000');
        await enterDescription(tester, 'Electricity');
        await save(tester);

        final tx = savedTransaction();
        expect(tx.paid, isFalse);
        expect(tx.paidDate, isNull);
        expect(tx.dueDate!.day, 15);
        expect(tx.dueDate!.isAfter(DateTime.now()), isTrue);
      },
    );

    testWidgets('TRX-010: the user can override the switch', (tester) async {
      await pump(tester);

      await pickDateNextMonth(tester);
      await tapVisible(tester, find.byType(Switch));
      expect(paidSwitch(tester), isTrue);

      await enterAmount(tester, '18000');
      await enterDescription(tester, 'Prepaid');
      await save(tester);

      final tx = savedTransaction();
      expect(tx.paid, isTrue);
      expect(tx.paidDate, tx.dueDate);
    });

    testWidgets('TRX-010: a past bill turned unpaid is overdue', (
      tester,
    ) async {
      await pump(tester);

      await tapVisible(tester, find.byType(Switch));
      expect(paidSwitch(tester), isFalse);

      await enterAmount(tester, '18000');
      await enterDescription(tester, 'Internet');
      await save(tester);

      final tx = savedTransaction();
      expect(tx.paid, isFalse);
      expect(tx.paidDate, isNull);
      expect(tx.dueDate, isNotNull);
    });
  });

  group('TRX-011: repeat', () {
    testWidgets('TRX-011: monthly saves a template', (tester) async {
      await pump(tester);

      await tapVisible(tester, find.text('Monthly'));
      await enterAmount(tester, '200000');
      await enterDescription(tester, 'Rent');
      await save(tester);

      final tx = savedTransaction();
      expect(tx.isRecurring, isTrue);
      expect(tx.frequency, TransactionFrequency.monthly);
      expect(tx.parentRecurringId, isNull);
    });

    testWidgets('TRX-011: a legacy weekly item opens as "Doesn\'t repeat"', (
      tester,
    ) async {
      final weekly = tTransactionEntity.copyWith(
        isRecurring: true,
        frequency: TransactionFrequency.weekly,
      );

      await pump(tester, transaction: weekly);
      await save(tester);

      final event =
          verify(() => actionBloc.add(captureAny())).captured.single
              as UpdateTransactionEvent;
      expect(event.transaction.isRecurring, isFalse);
      expect(event.transaction.frequency, TransactionFrequency.none);
    });
  });

  group('TRX-012: last used account', () {
    testWidgets('TRX-012: a new form starts with the last used account', (
      tester,
    ) async {
      formState = const TransactionFormState(lastUsedAccountId: 'acc-nubank');

      await pump(tester);

      expect(find.text('Nubank card'), findsOneWidget);
      expect(find.text('Select Account'), findsNothing);
    });

    testWidgets('TRX-012: the account arriving after the form still fills it', (
      tester,
    ) async {
      await pump(tester);
      expect(find.text('Select Account'), findsOneWidget);

      formState = const TransactionFormState(lastUsedAccountId: 'acc-nubank');
      formStates.add(formState);
      await tester.pumpAndSettle();

      expect(find.text('Nubank card'), findsOneWidget);
    });

    testWidgets('TRX-012: an account the user already picked is kept', (
      tester,
    ) async {
      await pump(tester);

      await pickFromSheet(tester, 'Select Account', 'Checking Account');
      formState = const TransactionFormState(lastUsedAccountId: 'acc-nubank');
      formStates.add(formState);
      await tester.pumpAndSettle();

      expect(find.text('Checking Account'), findsOneWidget);
      expect(find.text('Nubank card'), findsNothing);
    });

    testWidgets('TRX-012: a deleted account is not used', (tester) async {
      final deleted = nubank.copyWithDeleted(DateTime(2026, 9, 1));
      when(
        () => accountBloc.state,
      ).thenReturn(AccountLoaded(accounts: [tAccountEntity, deleted]));
      formState = const TransactionFormState(lastUsedAccountId: 'acc-nubank');

      await pump(tester);

      expect(find.text('Select Account'), findsOneWidget);
    });

    testWidgets('TRX-012: an unknown account leaves the field empty', (
      tester,
    ) async {
      formState = const TransactionFormState(lastUsedAccountId: 'gone');

      await pump(tester);

      expect(find.text('Select Account'), findsOneWidget);
    });

    testWidgets('TRX-012: a successful save remembers the account', (
      tester,
    ) async {
      await pump(tester);

      await pickFromSheet(tester, 'Select Account', 'Checking Account');
      await enterAmount(tester, '2590');
      await enterDescription(tester, 'Bakery');
      await save(tester);

      actionStates.add(TransactionActionSuccess());
      await tester.pumpAndSettle();

      verify(
        () => formBloc.add(const TransactionFormAccountRemembered('acc-1')),
      ).called(1);
      expect(saved, 1);
    });
  });

  group('TRX-008: clearing and keeping values', () {
    testWidgets('TRX-009: a category can be cleared again', (tester) async {
      await pump(tester);

      await pickFromSheet(tester, 'Select Category', 'Leisure');
      expect(find.text('Leisure'), findsOneWidget);

      await pickFromSheet(tester, 'Leisure', 'No category');

      expect(find.text('Select Category'), findsOneWidget);
      await enterAmount(tester, '2590');
      await enterDescription(tester, 'Bakery');
      await save(tester);
      expect(savedTransaction().category, isNull);
    });

    testWidgets('TRX-012: a prefilled account can be cleared', (tester) async {
      formState = const TransactionFormState(lastUsedAccountId: 'acc-nubank');
      await pump(tester);
      expect(find.text('Nubank card'), findsOneWidget);

      await pickFromSheet(tester, 'Nubank card', 'No account');

      expect(find.text('Select Account'), findsOneWidget);
      await enterAmount(tester, '2590');
      await enterDescription(tester, 'Bakery');
      await save(tester);
      expect(savedTransaction().accountFrom, isNull);
    });

    testWidgets('TRX-009: a description without a rule takes back an '
        'auto-filled category', (tester) async {
      await pump(tester);

      formState = const TransactionFormState(
        suggestedCategoryId: 'category-1',
        suggestionRevision: 1,
      );
      formStates.add(formState);
      await tester.pumpAndSettle();
      expect(find.text('Groceries'), findsOneWidget);

      formState = const TransactionFormState(suggestionRevision: 2);
      formStates.add(formState);
      await tester.pumpAndSettle();

      expect(find.text('Select Category'), findsOneWidget);
    });

    testWidgets('TRX-009: an old suggestion is not applied again by '
        'unrelated emits', (tester) async {
      await pump(tester);

      formState = const TransactionFormState(
        suggestedCategoryId: 'category-1',
        suggestionRevision: 1,
      );
      formStates.add(formState);
      await tester.pumpAndSettle();
      await pickFromSheet(tester, 'Groceries', 'No category');

      formState = const TransactionFormState(
        suggestedCategoryId: 'category-1',
        suggestionRevision: 1,
        lastUsedAccountId: 'acc-1',
      );
      formStates.add(formState);
      await tester.pumpAndSettle();

      expect(find.text('Select Category'), findsOneWidget);
    });
  });

  group('TRX-013: editing', () {
    testWidgets('TRX-013: a legacy item shows its notes as the description', (
      tester,
    ) async {
      final legacy = tTransactionEntity.copyWith(
        notes: 'Compra no débito - PADARIA',
      );

      await pump(tester, transaction: legacy);

      expect(
        tester.widget<TextFormField>(descriptionField()).controller!.text,
        'Compra no débito - PADARIA',
      );
      // The notes keep their text and open under "More options".
      expect(find.text('NOTES & REMINDERS'), findsOneWidget);
    });

    testWidgets('TRX-010: an unchanged paid item keeps its paid state', (
      tester,
    ) async {
      final paid = tTransactionEntity.copyWith(
        description: 'Coffee',
        paidDate: DateTime(2026, 7, 7),
      );

      await pump(tester, transaction: paid);
      await save(tester);

      final event =
          verify(() => actionBloc.add(captureAny())).captured.single
              as UpdateTransactionEvent;
      expect(event.transaction.id, paid.id);
      expect(event.transaction.paid, isTrue);
      expect(event.transaction.paidDate, DateTime(2026, 7, 7));
      expect(event.transaction.description, 'Coffee');
      expect(event.transaction.createdAt, paid.createdAt);
    });

    testWidgets('TRX-014: editing keeps an occurrence paid after its due date '
        'in its own month', (tester) async {
      final occurrence = tTransactionEntity.copyWith(
        description: 'Rent',
        paid: true,
        dueDate: DateTime(2026, 9, 10),
        paidDate: DateTime(2026, 10, 2),
        parentRecurringId: 'rent',
      );

      await pump(tester, transaction: occurrence);
      await save(tester);

      final event =
          verify(() => actionBloc.add(captureAny())).captured.single
              as UpdateTransactionEvent;
      expect(event.transaction.dueDate, DateTime(2026, 9, 10));
      expect(event.transaction.paidDate, DateTime(2026, 10, 2));
      expect(event.transaction.parentRecurringId, 'rent');
    });

    testWidgets('TRX-008: editing keeps the category and account while their '
        'lookups have not resolved', (tester) async {
      when(() => categoryBloc.state).thenReturn(CategoryInitial());
      when(() => accountBloc.state).thenReturn(AccountInitial());
      final stored = tTransactionEntity.copyWith(
        description: 'Coffee',
        category: 'category-1',
        accountFrom: 'acc-1',
      );

      await pump(tester, transaction: stored);
      await save(tester);

      final event =
          verify(() => actionBloc.add(captureAny())).captured.single
              as UpdateTransactionEvent;
      expect(event.transaction.category, 'category-1');
      expect(event.transaction.accountFrom, 'acc-1');
    });

    testWidgets('TRX-002: a legacy transfer stays a transfer with both '
        'accounts', (tester) async {
      final transfer = tTransactionEntity.copyWith(
        type: TransactionType.transfer,
        description: 'Move',
        accountFrom: 'acc-1',
        accountTo: 'acc-nubank',
      );

      await pump(tester, transaction: transfer);
      await save(tester);

      final event =
          verify(() => actionBloc.add(captureAny())).captured.single
              as UpdateTransactionEvent;
      expect(event.transaction.type, TransactionType.transfer);
      expect(event.transaction.accountFrom, 'acc-1');
      expect(event.transaction.accountTo, 'acc-nubank');
    });

    testWidgets('TRX-010: an unpaid item stays unpaid with no paidDate', (
      tester,
    ) async {
      final unpaid = tTransactionEntity.copyWith(
        description: 'Electricity',
        paid: false,
        dueDate: DateTime(2026, 10, 12),
      );

      await pump(tester, transaction: unpaid);
      await save(tester);

      final event =
          verify(() => actionBloc.add(captureAny())).captured.single
              as UpdateTransactionEvent;
      expect(event.transaction.paid, isFalse);
      expect(event.transaction.paidDate, isNull);
      expect(event.transaction.dueDate, DateTime(2026, 10, 12));
    });
  });
}

extension on AccountEntity {
  AccountEntity copyWithDeleted(DateTime at) => AccountEntity(
    id: id,
    userId: userId,
    name: name,
    category: category,
    dueDay: dueDay,
    createdAt: createdAt,
    deletedAt: at,
  );
}
