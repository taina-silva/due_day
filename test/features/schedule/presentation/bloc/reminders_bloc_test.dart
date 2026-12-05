import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart' as dartz;
import 'package:due_day/core/errors/failures.dart';
import 'package:due_day/core/services/notification_service.dart';
import 'package:due_day/core/settings/settings_state.dart';
import 'package:due_day/features/accounts/domain/entities/account_category.dart';
import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:due_day/features/accounts/domain/usecases/account_usecases.dart';
import 'package:due_day/features/accounts/domain/usecases/plan_card_bill_reminders.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_event.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_state.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/domain/usecases/category_usecases.dart';
import 'package:due_day/features/notifications/domain/entities/notification_entity.dart';
import 'package:due_day/features/schedule/presentation/bloc/reminders_bloc.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/usecases/classify_transaction_reminders.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:mocktail/mocktail.dart';

import '../../../transactions/helpers/transaction_test_helpers.dart';

class MockGetAccounts extends Mock implements GetAccounts {}

class MockGetCategories extends Mock implements GetCategories {}

class MockAuthBloc extends MockBloc<AuthEvent, AuthState> implements AuthBloc {}

void main() {
  late MockGetTransactions getTransactions;
  late MockGetAccounts getAccounts;
  late MockGetCategories getCategories;
  late MockSettingsBloc settingsBloc;
  late MockAuthBloc authBloc;
  late MockNotificationService notificationService;
  late MockAddNotification addNotification;

  late StreamController<Either<Failure, List<TransactionEntity>>> transactions;
  late StreamController<Either<Failure, List<AccountEntity>>> accounts;
  late StreamController<Either<Failure, List<CategoryEntity>>> categories;
  late StreamController<SettingsState> settingsStream;
  late StreamController<AuthState> authStream;
  late SettingsState settings;
  late DateTime now;
  late RemindersBloc bloc;

  setUpAll(() async {
    await initializeDateFormatting('en');
    await initializeDateFormatting('pt');
    registerFallbackValue(
      NotificationEntity(
        id: 'fallback',
        userId: 'user-1',
        title: 't',
        description: 'd',
        timestamp: DateTime(2026),
        read: false,
        isUrgent: false,
        type: NotificationType.dueToday,
      ),
    );
  });

  setUp(() {
    getTransactions = MockGetTransactions();
    getAccounts = MockGetAccounts();
    getCategories = MockGetCategories();
    settingsBloc = MockSettingsBloc();
    authBloc = MockAuthBloc();
    notificationService = MockNotificationService();
    addNotification = MockAddNotification();

    transactions = StreamController.broadcast();
    accounts = StreamController.broadcast();
    categories = StreamController.broadcast();
    settingsStream = StreamController.broadcast();
    authStream = StreamController.broadcast();
    settings = const SettingsState(languageCode: 'en');
    now = DateTime(2026, 10, 6, 8);

    when(() => getTransactions()).thenAnswer((_) => transactions.stream);
    when(() => getAccounts()).thenAnswer((_) => accounts.stream);
    when(() => getCategories()).thenAnswer((_) => categories.stream);
    when(() => settingsBloc.state).thenAnswer((_) => settings);
    when(() => settingsBloc.stream).thenAnswer((_) => settingsStream.stream);
    when(() => authBloc.state).thenReturn(AuthAuthenticated(user: tUserEntity));
    when(() => authBloc.stream).thenAnswer((_) => authStream.stream);

    when(
      () => notificationService.cancelBillReminders(),
    ).thenAnswer((_) async {});
    when(
      () => notificationService.ensureBillChannel(
        name: any(named: 'name'),
        description: any(named: 'description'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => notificationService.scheduleReminder(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        channelName: any(named: 'channelName'),
        channelDescription: any(named: 'channelDescription'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => addNotification(any()),
    ).thenAnswer((_) async => const dartz.Right(null));

    bloc = RemindersBloc(
      getTransactions: getTransactions,
      getAccounts: getAccounts,
      getCategories: getCategories,
      settingsBloc: settingsBloc,
      authBloc: authBloc,
      notificationService: notificationService,
      addNotification: addNotification,
      classifyTransactionReminders: ClassifyTransactionReminders(),
      planCardBillReminders: PlanCardBillReminders(),
      clock: () => now,
    );
  });

  tearDown(() async {
    await bloc.close();
    for (final controller in [
      transactions,
      accounts,
      categories,
      settingsStream,
      authStream,
    ]) {
      await controller.close();
    }
  });

  TransactionEntity bill({
    String id = 'electricity',
    String? description = 'Electricity',
    String? notes,
    String? category,
    double amount = 180,
    DateTime? due,
    bool paid = false,
  }) {
    return TransactionEntity(
      id: id,
      userId: 'user-1',
      type: TransactionType.expense,
      amount: amount,
      category: category,
      dueDate: due ?? DateTime(2026, 10, 12),
      paid: paid,
      isRecurring: false,
      description: description,
      notes: notes,
      createdAt: DateTime(2026, 10, 1),
    );
  }

  AccountEntity card({int dueDay = 7}) => AccountEntity(
    id: 'card-1',
    userId: 'user-1',
    name: 'Nubank card',
    category: AccountCategory.creditCard,
    dueDay: dueDay,
    createdAt: DateTime(2026, 1, 1),
  );

  /// Answers every source once, as the data layer does on start.
  Future<void> load({
    List<TransactionEntity> txs = const [],
    List<AccountEntity> accs = const [],
    List<CategoryEntity> cats = const [],
  }) async {
    await pumpEventQueue();
    transactions.add(Right(txs));
    accounts.add(Right(accs));
    categories.add(Right(cats));
    await pumpEventQueue();
  }

  /// Captured arguments, four per call: id, title, body, date.
  List<List<Object?>> calls() {
    final captured = verify(
      () => notificationService.scheduleReminder(
        id: captureAny(named: 'id'),
        title: captureAny(named: 'title'),
        body: captureAny(named: 'body'),
        scheduledDate: captureAny(named: 'scheduledDate'),
        channelName: any(named: 'channelName'),
        channelDescription: any(named: 'channelDescription'),
      ),
    ).captured;
    return [
      for (var i = 0; i < captured.length; i += 4) captured.sublist(i, i + 4),
    ];
  }

  test(
    'SCH-004: electricity gets the day-before and the due-day reminder',
    () async {
      await load(txs: [bill()]);

      final result = calls();
      expect(result, hasLength(2));
      final byDate = {for (final c in result) c[3] as DateTime: c};

      final before = byDate[DateTime(2026, 10, 11, 9)]!;
      expect(
        before[0],
        NotificationService.billReminderId('electricity:dueTomorrow'),
      );
      expect(before[1], 'Bill due tomorrow!');
      expect(before[2], contains('Electricity'));
      expect(before[2], contains(r'R$180.00'));

      final onDay = byDate[DateTime(2026, 10, 12, 9)]!;
      expect(
        onDay[0],
        NotificationService.billReminderId('electricity:dueToday'),
      );
      expect(onDay[1], 'Bill due today!');
      expect(onDay[2], contains(r'R$180.00'));
      verify(() => notificationService.cancelBillReminders()).called(1);
      verify(() => addNotification(any())).called(2);
    },
  );

  test('SCH-004: amounts and texts follow the Portuguese language', () async {
    settings = const SettingsState(languageCode: 'pt');

    await load(txs: [bill()]);

    final result = calls();
    expect(result, hasLength(2));
    for (final call in result) {
      expect(call[2], contains('180,00'));
      expect(call[2], contains('Electricity'));
    }
  });

  test(
    'SCH-004: nothing is scheduled until every source has answered',
    () async {
      await pumpEventQueue();
      transactions.add(Right([bill()]));
      accounts.add(const Right([]));
      await pumpEventQueue();

      verifyNever(() => notificationService.cancelBillReminders());

      categories.add(const Right([]));
      await pumpEventQueue();

      verify(() => notificationService.cancelBillReminders()).called(1);
    },
  );

  test('SCH-004: a legacy item shows its notes, then its category', () async {
    final category = CategoryEntity(
      id: 'cat-food',
      userId: 'user-1',
      name: 'Food',
      icon: 'i',
      color: '#000000',
      createdAt: DateTime(2026, 1, 1),
    );

    await load(
      txs: [
        bill(id: 'a', description: null, notes: 'Old memo'),
        bill(id: 'b', description: null, category: 'cat-food'),
        bill(id: 'c', description: null),
      ],
      cats: [category],
    );

    final bodies = calls().map((c) => c[2] as String).toList();
    expect(bodies.where((b) => b.contains('Old memo')), hasLength(2));
    expect(bodies.where((b) => b.contains("'Food'")), hasLength(2));
    expect(bodies.where((b) => b.contains("'Transaction'")), hasLength(2));
  });

  test('SCH-004: due today after 09:00 schedules nothing', () async {
    now = DateTime(2026, 10, 12, 10);

    await load(txs: [bill()]);

    verifyNever(
      () => notificationService.scheduleReminder(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        channelName: any(named: 'channelName'),
        channelDescription: any(named: 'channelDescription'),
      ),
    );
  });

  test(
    'SCH-004: an overdue bill gets an inbox entry and no OS notification',
    () async {
      await load(txs: [bill(due: DateTime(2026, 10, 1))]);

      verifyNever(
        () => notificationService.scheduleReminder(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          channelName: any(named: 'channelName'),
          channelDescription: any(named: 'channelDescription'),
        ),
      );
      final entry =
          verify(() => addNotification(captureAny())).captured.single
              as NotificationEntity;
      expect(entry.type, NotificationType.overdue);
    },
  );

  test('SCH-004: marking a bill paid cancels its reminders', () async {
    await load(txs: [bill()]);
    clearInteractions(notificationService);

    transactions.add(Right([bill(paid: true)]));
    await pumpEventQueue();

    verify(() => notificationService.cancelBillReminders()).called(1);
    verifyNever(
      () => notificationService.scheduleReminder(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        channelName: any(named: 'channelName'),
        channelDescription: any(named: 'channelDescription'),
      ),
    );
  });

  test('SCH-006: an unchanged plan is not applied again', () async {
    await load(txs: [bill()]);
    clearInteractions(notificationService);

    transactions.add(Right([bill()]));
    await pumpEventQueue();

    verifyNever(() => notificationService.cancelBillReminders());
  });

  test('SCH-005: card reminders are scheduled with the account name', () async {
    now = DateTime(2026, 10, 2, 8);

    await load(accs: [card()]);

    final result = calls();
    expect(result, hasLength(4));
    final byDate = {for (final c in result) c[3] as DateTime: c};
    expect(byDate.keys, {
      DateTime(2026, 10, 4, 9),
      DateTime(2026, 10, 7, 9),
      DateTime(2026, 11, 4, 9),
      DateTime(2026, 11, 7, 9),
    });
    expect(byDate[DateTime(2026, 10, 4, 9)]![2], 'Nubank card bill due Oct 7');
    expect(byDate[DateTime(2026, 10, 7, 9)]![2], 'Nubank card bill due today');
    expect(
      byDate[DateTime(2026, 10, 7, 9)]![0],
      isNot(byDate[DateTime(2026, 10, 4, 9)]![0]),
    );
    for (final call in result) {
      expect(call[0], inInclusiveRange(501000000, 1000999999));
      expect(call[2], isNot(contains(r'R$')));
    }
  });

  test('SCH-005: removing the due day cancels the card reminders', () async {
    now = DateTime(2026, 10, 2, 8);
    await load(accs: [card()]);
    clearInteractions(notificationService);

    accounts.add(Right([card().copyWithoutDueDay()]));
    await pumpEventQueue();

    verify(() => notificationService.cancelBillReminders()).called(1);
    verifyNever(
      () => notificationService.scheduleReminder(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        channelName: any(named: 'channelName'),
        channelDescription: any(named: 'channelDescription'),
      ),
    );
  });

  test(
    'SCH-006: switching the language reschedules with the new texts',
    () async {
      await load(txs: [bill()]);
      clearInteractions(notificationService);

      settings = const SettingsState(languageCode: 'pt');
      settingsStream.add(settings);
      await pumpEventQueue();

      verify(() => notificationService.cancelBillReminders()).called(1);
      final result = calls();
      expect(result, hasLength(2));
      expect(result.first[2], contains('180,00'));
      verify(
        () => notificationService.ensureBillChannel(
          name: 'Lembretes de contas',
          description: any(named: 'description'),
        ),
      ).called(1);
    },
  );

  test('SCH-007: the bill channel is created with the app language', () async {
    await load(txs: [bill()]);

    verify(
      () => notificationService.ensureBillChannel(
        name: 'Bill reminders',
        description: any(named: 'description'),
      ),
    ).called(1);
  });

  test('SCH-006: turning push alerts off cancels everything', () async {
    await load(txs: [bill()]);
    clearInteractions(notificationService);

    settings = const SettingsState(
      languageCode: 'en',
      pushNotificationsEnabled: false,
    );
    settingsStream.add(settings);
    await pumpEventQueue();

    verify(() => notificationService.cancelBillReminders()).called(1);
    verifyNever(
      () => notificationService.scheduleReminder(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        channelName: any(named: 'channelName'),
        channelDescription: any(named: 'channelDescription'),
      ),
    );
  });

  test('SCH-006: turning push alerts back on schedules again', () async {
    settings = const SettingsState(
      languageCode: 'en',
      pushNotificationsEnabled: false,
    );
    settingsStream.add(settings);
    await load(txs: [bill()]);
    clearInteractions(notificationService);

    settings = const SettingsState(languageCode: 'en');
    settingsStream.add(settings);
    await pumpEventQueue();

    expect(calls(), hasLength(2));
  });

  test('SCH-006: sign-out cancels the reminders and stops following', () async {
    await load(txs: [bill()]);
    clearInteractions(notificationService);

    authStream.add(AuthUnauthenticated());
    await pumpEventQueue();

    verify(() => notificationService.cancelBillReminders()).called(1);

    transactions.add(Right([bill(id: 'later')]));
    await pumpEventQueue();

    verifyNoMoreInteractions(notificationService);
  });

  test(
    'SCH-002: refreshing never touches the weekly import reminder',
    () async {
      await load(txs: [bill()]);
      authStream.add(AuthUnauthenticated());
      await pumpEventQueue();

      verifyNever(() => notificationService.cancelImportReminder());
      verifyNever(
        () => notificationService.scheduleWeeklyImportReminder(
          title: any(named: 'title'),
          body: any(named: 'body'),
          channelName: any(named: 'channelName'),
          channelDescription: any(named: 'channelDescription'),
        ),
      );
    },
  );

  test('SCH-006: a failed read keeps the last known data', () async {
    await load(txs: [bill()]);
    clearInteractions(notificationService);

    transactions.add(const Left(ServerFailure('offline')));
    await pumpEventQueue();

    verifyNever(() => notificationService.cancelBillReminders());
  });

  test('SCH-006: a failed first read applies nothing', () async {
    await pumpEventQueue();
    transactions.add(const Left(ServerFailure('offline')));
    accounts.add(const Right([]));
    categories.add(const Right([]));
    await pumpEventQueue();

    verifyNever(() => notificationService.cancelBillReminders());

    transactions.add(Right([bill()]));
    await pumpEventQueue();

    expect(calls(), hasLength(2));
  });

  test('SCH-004: one failing reminder does not drop the rest', () async {
    when(
      () => notificationService.scheduleReminder(
        id: NotificationService.billReminderId('electricity:dueTomorrow'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        channelName: any(named: 'channelName'),
        channelDescription: any(named: 'channelDescription'),
      ),
    ).thenThrow(Exception('exact_alarms_not_permitted'));

    await load(txs: [bill()]);

    expect(calls(), hasLength(2));
    verify(() => addNotification(any())).called(2);
  });

  test('SCH-004: at most 60 reminders are scheduled, soonest first', () async {
    await load(
      txs: [
        for (var i = 0; i < 40; i++)
          bill(
            id: 'b$i',
            due: DateTime(2026, 10, 12).add(Duration(days: i)),
          ),
      ],
    );

    final result = calls();
    expect(result, hasLength(RemindersBloc.maxScheduled));
    final dates = result.map((c) => c[3] as DateTime).toList();
    expect(dates, orderedEquals([...dates]..sort()));
    // 40 bills × 2 = 80 planned: the 20 latest are the ones left out.
    expect(
      dates.last.isBefore(DateTime(2026, 10, 12).add(const Duration(days: 40))),
      isTrue,
    );
  });

  test('SCH-006: signing in later starts following', () async {
    await bloc.close();
    when(() => authBloc.state).thenReturn(AuthUnauthenticated());
    bloc = RemindersBloc(
      getTransactions: getTransactions,
      getAccounts: getAccounts,
      getCategories: getCategories,
      settingsBloc: settingsBloc,
      authBloc: authBloc,
      notificationService: notificationService,
      addNotification: addNotification,
      classifyTransactionReminders: ClassifyTransactionReminders(),
      planCardBillReminders: PlanCardBillReminders(),
      clock: () => now,
    );
    await pumpEventQueue();
    verifyNever(() => notificationService.cancelBillReminders());

    authStream.add(AuthAuthenticated(user: tUserEntity));
    await load(txs: [bill()]);

    expect(calls(), hasLength(2));
  });
}

extension on AccountEntity {
  AccountEntity copyWithoutDueDay() => AccountEntity(
    id: id,
    userId: userId,
    name: name,
    category: AccountCategory.checking,
    createdAt: createdAt,
  );
}
