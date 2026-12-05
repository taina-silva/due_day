import 'package:due_day/features/statement_import/domain/entities/parsed_statement_transaction.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';

/// Finds the scheduled expenses an imported expense may be paying (IMP-014).
///
/// A candidate is an unpaid expense, other than a weekly/bi-weekly template,
/// with a due date within
/// ±[maxDaysApart] days of the line's date and an amount within
/// ±[maxAmountPercent]% of the scheduled amount. A scheduled item belongs to
/// one line only: the closest one.
class FindMatchCandidates {
  static const int maxDaysApart = 5;
  static const int maxAmountPercent = 15;

  const FindMatchCandidates();

  /// [lines] maps an item index to its parsed line (only expenses that may
  /// be matched). Returns, per index, the candidates sorted by date
  /// distance, then amount distance.
  Map<int, List<TransactionEntity>> call({
    required Map<int, ParsedStatementTransaction> lines,
    required List<TransactionEntity> scheduled,
  }) {
    final result = <int, List<TransactionEntity>>{
      for (final index in lines.keys) index: <TransactionEntity>[],
    };

    for (final candidate in scheduled) {
      if (!_isEligible(candidate)) continue;

      int? bestIndex;
      _Distance? bestDistance;
      for (final entry in lines.entries) {
        final distance = _distance(entry.value, candidate);
        if (distance == null) continue;
        if (bestDistance == null ||
            distance.compareTo(bestDistance) < 0 ||
            (distance.compareTo(bestDistance) == 0 &&
                entry.key < (bestIndex ?? entry.key))) {
          bestIndex = entry.key;
          bestDistance = distance;
        }
      }
      if (bestIndex != null) result[bestIndex]!.add(candidate);
    }

    for (final entry in result.entries) {
      final line = lines[entry.key]!;
      entry.value.sort(
        (a, b) => _distance(line, a)!.compareTo(_distance(line, b)!),
      );
    }
    return result;
  }

  bool _isEligible(TransactionEntity t) =>
      t.type == TransactionType.expense &&
      !t.paid &&
      !t.isLegacyTemplate &&
      t.dueDate != null;

  _Distance? _distance(
    ParsedStatementTransaction line,
    TransactionEntity candidate,
  ) {
    final due = candidate.dueDate!;
    final days = DateTime.utc(
      line.date.year,
      line.date.month,
      line.date.day,
    ).difference(DateTime.utc(due.year, due.month, due.day)).inDays.abs();
    if (days > maxDaysApart) return null;

    final lineCents = (line.amount.abs() * 100).round();
    final scheduledCents = (candidate.amount * 100).round();
    final centsApart = (lineCents - scheduledCents).abs();
    if (centsApart * 100 > maxAmountPercent * scheduledCents) return null;

    return _Distance(days, centsApart);
  }
}

class _Distance implements Comparable<_Distance> {
  final int days;
  final int cents;

  const _Distance(this.days, this.cents);

  @override
  int compareTo(_Distance other) {
    final byDays = days.compareTo(other.days);
    return byDays != 0 ? byDays : cents.compareTo(other.cents);
  }
}
