import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:equatable/equatable.dart';

enum ReminderUrgency { overdue, dueToday, dueTomorrow }

class TransactionReminder extends Equatable {
  final TransactionEntity transaction;
  final ReminderUrgency urgency;
  final DateTime notifyAt;

  const TransactionReminder({
    required this.transaction,
    required this.urgency,
    required this.notifyAt,
  });

  /// Stable identity of this reminder: the same transaction and urgency
  /// always give the same key, so its OS notification can be replaced or
  /// cancelled later (SCH-004).
  String get key => '${transaction.id}:${urgency.name}';

  /// Whether an OS notification should be scheduled: overdue items get none,
  /// and times already past are skipped (SCH-004).
  bool isSchedulableAt(DateTime now) =>
      urgency != ReminderUrgency.overdue && notifyAt.isAfter(now);

  @override
  List<Object?> get props => [transaction, urgency, notifyAt];
}

/// Pure, synchronous classification of which reminders each unpaid expense
/// needs (overdue / due today / due tomorrow), with the [DateTime] each one
/// should notify at (SCH-004). Templates and occurrences count like any
/// other unpaid expense.
class ClassifyTransactionReminders {
  /// Local hour of day reminders fire at.
  static const int reminderHour = 9;

  List<TransactionReminder> call(
    List<TransactionEntity> transactions, {
    DateTime? now,
  }) {
    final currentNow = now ?? DateTime.now();
    final todayMidnight = DateTime(
      currentNow.year,
      currentNow.month,
      currentNow.day,
    );

    final reminders = <TransactionReminder>[];

    for (final t in transactions) {
      if (t.dueDate == null || t.paid || t.type != TransactionType.expense) {
        continue;
      }

      final dueDate = t.dueDate!;
      final dueDateMidnight = DateTime(
        dueDate.year,
        dueDate.month,
        dueDate.day,
      );

      if (dueDateMidnight.isBefore(todayMidnight)) {
        reminders.add(
          TransactionReminder(
            transaction: t,
            urgency: ReminderUrgency.overdue,
            notifyAt: dueDate,
          ),
        );
        continue;
      }

      final notifyDueDay = DateTime(
        dueDate.year,
        dueDate.month,
        dueDate.day,
        reminderHour,
      );

      if (dueDateMidnight.isAtSameMomentAs(todayMidnight)) {
        reminders.add(
          TransactionReminder(
            transaction: t,
            urgency: ReminderUrgency.dueToday,
            notifyAt: notifyDueDay,
          ),
        );
        continue;
      }

      // Due in the future: remind the day before and on the due date.
      reminders.add(
        TransactionReminder(
          transaction: t,
          urgency: ReminderUrgency.dueTomorrow,
          notifyAt: DateTime(
            dueDate.year,
            dueDate.month,
            dueDate.day - 1,
            reminderHour,
          ),
        ),
      );
      reminders.add(
        TransactionReminder(
          transaction: t,
          urgency: ReminderUrgency.dueToday,
          notifyAt: notifyDueDay,
        ),
      );
    }

    return reminders;
  }
}
