import 'package:due_day/core/utils/extensions/month_extension.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';

/// Works out which occurrences of the monthly and yearly templates are
/// missing (TRX-014). Pure: it only returns the transactions to create.
class PlanRecurringOccurrences {
  PlanRecurringOccurrences();

  /// The id of the occurrence of [templateId] due in [due]'s month. It is
  /// derived, not random, so creating it twice (two devices, or a stale first
  /// snapshot) writes the same document instead of a duplicate (TRX-014).
  static String occurrenceId(String templateId, DateTime due) =>
      '${templateId}_${due.year}${due.month.toString().padLeft(2, '0')}';

  /// For every template, one occurrence per month (monthly) or year
  /// (yearly) after the template's own, up to the last day of the month
  /// after [today]'s. A month that already has an occurrence of the template
  /// is skipped. Occurrences are always unpaid and have no `paidDate`.
  List<TransactionEntity> call({
    required List<TransactionEntity> transactions,
    required DateTime today,
  }) {
    final limit = DateTime(today.year, today.month + 2, 0);
    final planned = <TransactionEntity>[];

    for (final template in transactions) {
      if (!template.generatesOccurrences) continue;

      final start = (template.dueDate ?? template.createdAt).dayOnly;
      final existing = {
        for (final tx in transactions)
          if (tx.parentRecurringId == template.id && tx.dueDate != null)
            tx.dueDate!.monthStart,
      };

      for (var step = 1; ; step++) {
        final month = template.frequency == TransactionFrequency.monthly
            ? DateTime(start.year, start.month + step)
            : DateTime(start.year + step, start.month);
        final due = month.withDayClamped(start.day);
        if (due.isAfter(limit)) break;
        if (existing.contains(month)) continue;

        planned.add(
          TransactionEntity(
            id: occurrenceId(template.id, due),
            userId: template.userId,
            type: template.type,
            amount: template.amount,
            category: template.category,
            accountFrom: template.accountFrom,
            accountTo: template.accountTo,
            dueDate: due,
            paid: false,
            isRecurring: false,
            description: template.description,
            notes: template.notes,
            parentRecurringId: template.id,
            createdAt: today,
          ),
        );
      }
    }
    return planned;
  }
}
