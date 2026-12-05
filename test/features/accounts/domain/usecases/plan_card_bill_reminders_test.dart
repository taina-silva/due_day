import 'package:due_day/features/accounts/domain/entities/account_category.dart';
import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:due_day/features/accounts/domain/usecases/plan_card_bill_reminders.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final plan = PlanCardBillReminders();

  AccountEntity card({
    int? dueDay = 7,
    AccountCategory category = AccountCategory.creditCard,
    DateTime? deletedAt,
  }) {
    return AccountEntity(
      id: 'card-1',
      userId: 'user-1',
      name: 'Nubank card',
      category: category,
      dueDay: dueDay,
      createdAt: DateTime(2026, 1, 1),
      deletedAt: deletedAt,
    );
  }

  List<DateTime> times(List<CardBillReminder> reminders) =>
      reminders.map((r) => r.notifyAt).toList();

  test('SCH-005: due day 7 schedules the next two bills at 09:00', () {
    final reminders = plan([card()], now: DateTime(2026, 10, 2));

    expect(times(reminders), [
      DateTime(2026, 10, 4, 9),
      DateTime(2026, 10, 7, 9),
      DateTime(2026, 11, 4, 9),
      DateTime(2026, 11, 7, 9),
    ]);
    expect(reminders.map((r) => r.onDueDay), [false, true, false, true]);
    expect(reminders.first.dueDate, DateTime(2026, 10, 7));
  });

  test('SCH-005: a reminder already in the past is skipped', () {
    final reminders = plan([card()], now: DateTime(2026, 10, 5, 10));

    expect(times(reminders), [
      DateTime(2026, 10, 7, 9),
      DateTime(2026, 11, 4, 9),
      DateTime(2026, 11, 7, 9),
    ]);
  });

  test('SCH-005: due day 31 clamps to the month length', () {
    final reminders = plan([card(dueDay: 31)], now: DateTime(2026, 11, 1));

    expect(reminders.where((r) => r.onDueDay).map((r) => r.dueDate), [
      DateTime(2026, 11, 30),
      DateTime(2026, 12, 31),
    ]);
  });

  test('SCH-005: on the due day after 09:00 only later bills remain', () {
    final reminders = plan([card()], now: DateTime(2026, 10, 7, 10));

    expect(times(reminders), [
      DateTime(2026, 11, 4, 9),
      DateTime(2026, 11, 7, 9),
    ]);
  });

  test('SCH-005: a bill spanning the year end', () {
    final reminders = plan([card()], now: DateTime(2026, 12, 8));

    expect(reminders.where((r) => r.onDueDay).map((r) => r.dueDate), [
      DateTime(2027, 1, 7),
      DateTime(2027, 2, 7),
    ]);
  });

  test('SCH-005: checking, cash, deleted and due-day-less cards get none', () {
    final reminders = plan([
      card(category: AccountCategory.checking),
      card(category: AccountCategory.cash),
      card(deletedAt: DateTime(2026, 9, 1)),
      card(dueDay: null),
    ], now: DateTime(2026, 10, 2));

    expect(reminders, isEmpty);
  });

  test('SCH-005: keys are stable and distinct per bill and kind', () {
    final first = plan([card()], now: DateTime(2026, 10, 2));
    final later = plan([card()], now: DateTime(2026, 10, 3));

    expect(first.map((r) => r.key).toSet(), hasLength(4));
    expect(first.map((r) => r.key), later.map((r) => r.key));
  });
}
