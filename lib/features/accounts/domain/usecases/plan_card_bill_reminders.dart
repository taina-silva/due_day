import 'package:due_day/core/utils/extensions/month_extension.dart';
import 'package:due_day/features/accounts/domain/entities/account_category.dart';
import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:equatable/equatable.dart';

/// One notification for a credit card bill (SCH-005).
class CardBillReminder extends Equatable {
  final AccountEntity account;

  /// The bill's due date, at midnight.
  final DateTime dueDate;

  /// When the notification fires (09:00).
  final DateTime notifyAt;

  /// True for the reminder on the due date, false for the early one.
  final bool onDueDay;

  const CardBillReminder({
    required this.account,
    required this.dueDate,
    required this.notifyAt,
    required this.onDueDay,
  });

  /// Stable identity: the same account, due date, and kind always give the
  /// same key (SCH-005).
  String get key =>
      'card:${account.id}:${dueDate.toIso8601String().substring(0, 10)}:'
      '${onDueDay ? 'day' : 'before'}';

  @override
  List<Object?> get props => [account, dueDate, notifyAt, onDueDay];
}

/// Plans the credit card bill reminders (SCH-005). Pure.
class PlanCardBillReminders {
  /// Local hour of day reminders fire at.
  static const int reminderHour = 9;

  /// Days before the due date of the early reminder.
  static const int daysBefore = 3;

  /// How many upcoming due dates are planned per card.
  static const int dueDatesAhead = 2;

  /// For each active credit card account with a due day: its next two due
  /// dates, each with a reminder [daysBefore] days earlier and one on the
  /// day, at 09:00. Times that are not after [now] are left out.
  List<CardBillReminder> call(List<AccountEntity> accounts, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final today = current.dayOnly;
    final reminders = <CardBillReminder>[];

    for (final account in accounts) {
      final dueDay = account.dueDay;
      if (account.category != AccountCategory.creditCard ||
          account.deletedAt != null ||
          dueDay == null) {
        continue;
      }

      var month = today.monthStart;
      var found = 0;
      while (found < dueDatesAhead) {
        final due = month.withDayClamped(dueDay);
        month = month.nextMonthStart;
        if (due.isBefore(today)) continue;
        found++;

        final before = DateTime(
          due.year,
          due.month,
          due.day - daysBefore,
          reminderHour,
        );
        final onDay = DateTime(due.year, due.month, due.day, reminderHour);
        for (final (notifyAt, onDueDay) in [(before, false), (onDay, true)]) {
          if (!notifyAt.isAfter(current)) continue;
          reminders.add(
            CardBillReminder(
              account: account,
              dueDate: due,
              notifyAt: notifyAt,
              onDueDay: onDueDay,
            ),
          );
        }
      }
    }
    return reminders;
  }
}
