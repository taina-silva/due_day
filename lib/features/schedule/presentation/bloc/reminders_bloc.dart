import 'dart:async';

import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/l10n/l10n_resolver.dart';
import 'package:due_day/core/services/notification_service.dart';
import 'package:due_day/core/settings/settings_bloc.dart';
import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:due_day/features/accounts/domain/usecases/account_usecases.dart';
import 'package:due_day/features/accounts/domain/usecases/plan_card_bill_reminders.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_state.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/domain/usecases/category_usecases.dart';
import 'package:due_day/features/categories/presentation/utils/category_l10n_extension.dart';
import 'package:due_day/features/notifications/domain/entities/notification_entity.dart';
import 'package:due_day/features/notifications/domain/usecases/notification_usecases.dart';
import 'package:due_day/features/schedule/presentation/bloc/reminders_event.dart';
import 'package:due_day/features/schedule/presentation/bloc/reminders_state.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/usecases/classify_transaction_reminders.dart';
import 'package:due_day/features/transactions/domain/usecases/transaction_usecases.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// Keeps the bill (SCH-004) and credit card (SCH-005) reminders in step with
/// the user's data (SCH-006).
///
/// App-wide: it follows the transactions, accounts and categories itself
/// (never a screen's filtered list), the app language and the push alerts
/// switch, and it cancels everything on sign-out. Every change recomputes the
/// whole plan; an unchanged plan is not applied again. Weekly import
/// reminders are never touched (SCH-002).
class RemindersBloc extends Bloc<RemindersEvent, RemindersState> {
  /// Most OS notifications scheduled at once (iOS allows 64 pending).
  static const int maxScheduled = 60;

  final GetTransactions getTransactions;
  final GetAccounts getAccounts;
  final GetCategories getCategories;
  final SettingsBloc settingsBloc;
  final AuthBloc authBloc;
  final NotificationService notificationService;
  final AddNotification addNotification;
  final ClassifyTransactionReminders classifyTransactionReminders;
  final PlanCardBillReminders planCardBillReminders;
  final DateTime Function() _clock;

  StreamSubscription<dynamic>? _transactionsSubscription;
  StreamSubscription<dynamic>? _accountsSubscription;
  StreamSubscription<dynamic>? _categoriesSubscription;
  late final StreamSubscription<AuthState> _authSubscription;
  late final StreamSubscription<dynamic> _settingsSubscription;

  String? _userId;
  List<TransactionEntity>? _transactions;
  List<AccountEntity>? _accounts;
  List<CategoryEntity>? _categories;
  _Plan? _lastPlan;
  late String _lastLanguage;
  late bool _lastPush;

  RemindersBloc({
    required this.getTransactions,
    required this.getAccounts,
    required this.getCategories,
    required this.settingsBloc,
    required this.authBloc,
    required this.notificationService,
    required this.addNotification,
    required this.classifyTransactionReminders,
    required this.planCardBillReminders,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const RemindersState()) {
    // One handler, one queue: a refresh never overlaps another event.
    on<RemindersEvent>(
      _onEvent,
      transformer: (events, mapper) => events.asyncExpand(mapper),
    );

    _lastLanguage = settingsBloc.state.languageCode;
    _lastPush = settingsBloc.state.pushNotificationsEnabled;
    _settingsSubscription = settingsBloc.stream.listen((settings) {
      if (settings.languageCode == _lastLanguage &&
          settings.pushNotificationsEnabled == _lastPush) {
        return;
      }
      _lastLanguage = settings.languageCode;
      _lastPush = settings.pushNotificationsEnabled;
      add(const RemindersSettingsChanged());
    });

    _authSubscription = authBloc.stream.listen(_onAuthState);
    _onAuthState(authBloc.state);
  }

  void _onAuthState(AuthState authState) {
    if (authState is AuthAuthenticated) {
      if (_userId != authState.user.uid) {
        add(RemindersStarted(authState.user.uid));
      }
    } else if (authState is AuthUnauthenticated && _userId != null) {
      add(const RemindersStopped());
    }
  }

  Future<void> _onEvent(
    RemindersEvent event,
    Emitter<RemindersState> emit,
  ) async {
    switch (event) {
      case RemindersStarted():
        _stopFollowing();
        _userId = event.userId;
        _startFollowing();
      case RemindersStopped():
        _stopFollowing();
        await _safely(notificationService.cancelBillReminders);
      case RemindersTransactionsChanged():
        _transactions = event.transactions ?? _transactions;
        await _refresh(emit);
      case RemindersAccountsChanged():
        _accounts = event.accounts ?? _accounts;
        await _refresh(emit);
      case RemindersCategoriesChanged():
        _categories = event.categories ?? _categories;
        await _refresh(emit);
      case RemindersSettingsChanged():
        await _refresh(emit);
    }
  }

  void _startFollowing() {
    // A failed read keeps the last known data, and a source that never
    // answers keeps the plan from being applied: a read error must never
    // cancel reminders that are still valid.
    _transactionsSubscription = getTransactions().listen(
      (result) => add(RemindersTransactionsChanged(result.toNullable())),
      onError: (Object _) {},
    );
    _accountsSubscription = getAccounts().listen(
      (result) => add(RemindersAccountsChanged(result.toNullable())),
      onError: (Object _) {},
    );
    _categoriesSubscription = getCategories().listen(
      (result) => add(RemindersCategoriesChanged(result.toNullable())),
      onError: (Object _) {},
    );
  }

  void _stopFollowing() {
    _transactionsSubscription?.cancel();
    _accountsSubscription?.cancel();
    _categoriesSubscription?.cancel();
    _transactionsSubscription = null;
    _accountsSubscription = null;
    _categoriesSubscription = null;
    _userId = null;
    _transactions = null;
    _accounts = null;
    _categories = null;
    _lastPlan = null;
  }

  Future<void> _refresh(Emitter<RemindersState> emit) async {
    final transactions = _transactions;
    final accounts = _accounts;
    final categories = _categories;
    if (_userId == null ||
        transactions == null ||
        accounts == null ||
        categories == null) {
      return; // Wait until every source has answered once.
    }

    final settings = settingsBloc.state;
    final plan = settings.pushNotificationsEnabled
        ? _buildPlan(
            transactions: transactions,
            accounts: accounts,
            categories: categories,
            l10n: resolveLocalizations(settings.languageCode),
            languageCode: settings.languageCode,
          )
        : const _Plan();

    if (plan == _lastPlan) return;
    _lastPlan = plan;

    final applied = await _safely(() => _apply(plan));
    if (!applied) {
      _lastPlan = null; // Try again on the next change.
      return;
    }
    emit(RemindersState(scheduledCount: plan.scheduled.length));
  }

  _Plan _buildPlan({
    required List<TransactionEntity> transactions,
    required List<AccountEntity> accounts,
    required List<CategoryEntity> categories,
    required AppLocalizations l10n,
    required String languageCode,
  }) {
    final now = _clock();
    final currency = NumberFormat.currency(
      locale: languageCode,
      symbol: r'R$',
      decimalDigits: 2,
    );
    final dateFormat = DateFormat.MMMd(languageCode);
    final categoryNames = {
      for (final c in categories) c.id: l10n.categoryDisplayName(c),
    };

    final scheduled = <_ScheduledReminder>[];
    final inbox = <NotificationEntity>[];

    for (final reminder in classifyTransactionReminders(
      transactions,
      now: now,
    )) {
      final t = reminder.transaction;
      final name =
          t.displayName(categoryName: categoryNames[t.category]) ??
          l10n.defaultTransaction;
      final amount = currency.format(t.amount);

      final (
        title,
        body,
        type,
        isUrgent,
        idSuffix,
      ) = switch (reminder.urgency) {
        ReminderUrgency.overdue => (
          l10n.transactionsNotificationOverdueTitle,
          l10n.transactionsNotificationOverdueBody(
            name,
            amount,
            dateFormat.format(t.dueDate!),
          ),
          NotificationType.overdue,
          true,
          'overdue',
        ),
        ReminderUrgency.dueToday => (
          l10n.transactionsNotificationDueTodayTitle,
          l10n.transactionsNotificationDueTodayBody(name, amount),
          NotificationType.dueToday,
          true,
          'due_today',
        ),
        ReminderUrgency.dueTomorrow => (
          l10n.transactionsNotificationDueTomorrowTitle,
          l10n.transactionsNotificationDueTomorrowBody(name, amount),
          NotificationType.upcomingDue,
          false,
          'day_before',
        ),
      };

      if (reminder.isSchedulableAt(now)) {
        scheduled.add(
          _ScheduledReminder(
            id: NotificationService.billReminderId(reminder.key),
            title: title,
            body: body,
            at: reminder.notifyAt,
          ),
        );
      }
      inbox.add(
        NotificationEntity(
          id: '${t.id}_$idSuffix',
          userId: t.userId,
          title: title,
          description: body,
          timestamp: reminder.notifyAt,
          read: false,
          isUrgent: isUrgent,
          type: type,
        ),
      );
    }

    for (final reminder in planCardBillReminders(accounts, now: now)) {
      final account = reminder.account.name;
      scheduled.add(
        _ScheduledReminder(
          id: NotificationService.cardReminderId(reminder.key),
          title: reminder.onDueDay
              ? l10n.cardBillReminderTodayTitle
              : l10n.cardBillReminderTitle,
          body: reminder.onDueDay
              ? l10n.cardBillReminderTodayBody(account)
              : l10n.cardBillReminderBody(
                  account,
                  dateFormat.format(reminder.dueDate),
                ),
          at: reminder.notifyAt,
        ),
      );
    }

    // iOS keeps at most 64 pending local notifications: keep the soonest.
    scheduled.sort((a, b) => a.at.compareTo(b.at));

    return _Plan(
      scheduled: scheduled.take(maxScheduled).toList(),
      inbox: inbox,
      channelName: l10n.billReminderChannelName,
      channelDescription: l10n.billReminderChannelDescription,
    );
  }

  Future<void> _apply(_Plan plan) async {
    await notificationService.cancelBillReminders();
    if (plan.channelName.isEmpty) return; // Push alerts are off.

    await notificationService.ensureBillChannel(
      name: plan.channelName,
      description: plan.channelDescription,
    );
    // One failing reminder must not drop the rest of the plan.
    for (final reminder in plan.scheduled) {
      await _safely(
        () => notificationService.scheduleReminder(
          id: reminder.id,
          title: reminder.title,
          body: reminder.body,
          scheduledDate: reminder.at,
          channelName: plan.channelName,
          channelDescription: plan.channelDescription,
        ),
      );
    }
    for (final entry in plan.inbox) {
      await _safely(() => addNotification(entry));
    }
  }

  /// Notifications are best-effort: a plugin failure must never break the
  /// app. Returns whether [action] completed.
  Future<bool> _safely(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> close() {
    _stopFollowing();
    _authSubscription.cancel();
    _settingsSubscription.cancel();
    return super.close();
  }
}

/// One OS notification to schedule.
class _ScheduledReminder extends Equatable {
  final int id;
  final String title;
  final String body;
  final DateTime at;

  const _ScheduledReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.at,
  });

  @override
  List<Object?> get props => [id, title, body, at];
}

/// Everything one refresh applies. An empty channel name means push alerts
/// are off: nothing is scheduled.
class _Plan extends Equatable {
  final List<_ScheduledReminder> scheduled;
  final List<NotificationEntity> inbox;
  final String channelName;
  final String channelDescription;

  const _Plan({
    this.scheduled = const [],
    this.inbox = const [],
    this.channelName = '',
    this.channelDescription = '',
  });

  @override
  List<Object?> get props => [
    scheduled,
    inbox,
    channelName,
    channelDescription,
  ];
}
