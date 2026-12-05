/// Where a calendar month sits relative to today (DSH-008).
enum MonthKind { past, current, future }

/// A half-open date range: [start] inclusive, [end] exclusive.
typedef DateRange = ({DateTime start, DateTime end});

/// Pure Dart calendar-month helpers shared by the domain layer (DSH-008,
/// DSH-009, DSH-011).
extension MonthExtension on DateTime {
  /// First day of this date's month, at midnight.
  DateTime get monthStart => DateTime(year, month);

  /// First day of the following month.
  DateTime get nextMonthStart => DateTime(year, month + 1);

  /// First day of the previous month.
  DateTime get previousMonthStart => DateTime(year, month - 1);

  /// Number of days in this date's month.
  int get daysInMonth => DateTime(year, month + 1, 0).day;

  /// Midnight of this date.
  DateTime get dayOnly => DateTime(year, month, day);

  /// This date's month relative to [today]'s month.
  MonthKind monthKindAt(DateTime today) {
    final thisMonth = monthStart;
    final todayMonth = today.monthStart;
    if (thisMonth.isBefore(todayMonth)) return MonthKind.past;
    if (thisMonth.isAfter(todayMonth)) return MonthKind.future;
    return MonthKind.current;
  }

  /// The date with this month and [dayOfMonth], clamped to the month's last
  /// day (e.g. day 31 in November is November 30).
  DateTime withDayClamped(int dayOfMonth) {
    final last = daysInMonth;
    return DateTime(year, month, dayOfMonth > last ? last : dayOfMonth);
  }

  /// Whole range of this date's month.
  DateRange get monthRange => (start: monthStart, end: nextMonthStart);

  /// The range of the previous month that [monthRange] is compared with
  /// (DSH-009).
  ///
  /// For the current month it is day 1 through [today]'s day of month,
  /// limited to the previous month's last day. For any other month it is the
  /// whole previous month.
  DateRange previousPeriod(DateTime today) {
    final previous = previousMonthStart;
    if (monthKindAt(today) != MonthKind.current) return previous.monthRange;
    final days = today.day < previous.daysInMonth
        ? today.day
        : previous.daysInMonth;
    return (
      start: previous,
      end: DateTime(previous.year, previous.month, days + 1),
    );
  }
}

extension DateRangeExtension on DateRange {
  bool contains(DateTime date) => !date.isBefore(start) && date.isBefore(end);
}
