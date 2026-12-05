import 'package:due_day/core/utils/extensions/month_extension.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('monthKindAt (DSH-008)', () {
    final today = DateTime(2026, 10, 6);

    test('an earlier month is past', () {
      expect(DateTime(2026, 9, 15).monthKindAt(today), MonthKind.past);
      expect(DateTime(2025, 12).monthKindAt(today), MonthKind.past);
    });

    test('any day of the current month is current', () {
      expect(DateTime(2026, 10).monthKindAt(today), MonthKind.current);
      expect(DateTime(2026, 10, 31).monthKindAt(today), MonthKind.current);
    });

    test('a later month is future', () {
      expect(DateTime(2026, 11).monthKindAt(today), MonthKind.future);
      expect(DateTime(2027, 1).monthKindAt(today), MonthKind.future);
    });
  });

  group('previousPeriod (DSH-009)', () {
    test('DSH-009: current month compares day 1 through today', () {
      final range = DateTime(2026, 10).previousPeriod(DateTime(2026, 10, 6));

      expect(range.start, DateTime(2026, 9));
      expect(range.end, DateTime(2026, 9, 7));
      expect(range.contains(DateTime(2026, 9, 6, 23, 59)), isTrue);
      expect(range.contains(DateTime(2026, 9, 7)), isFalse);
    });

    test('DSH-009: past month compares the whole previous month', () {
      final range = DateTime(2026, 9).previousPeriod(DateTime(2026, 10, 6));

      expect(range.start, DateTime(2026, 8));
      expect(range.end, DateTime(2026, 9));
    });

    test('DSH-009: Mar 31 limits the period to all of February', () {
      final range = DateTime(2026, 3).previousPeriod(DateTime(2026, 3, 31));

      expect(range.start, DateTime(2026, 2));
      expect(range.end, DateTime(2026, 3));
    });

    test('the year boundary goes back to December', () {
      final range = DateTime(2026, 1).previousPeriod(DateTime(2026, 1, 15));

      expect(range.start, DateTime(2025, 12));
      expect(range.end, DateTime(2025, 12, 16));
    });
  });

  group('withDayClamped (DSH-011)', () {
    test('day 31 in November is November 30', () {
      expect(DateTime(2026, 11).withDayClamped(31), DateTime(2026, 11, 30));
    });

    test('day 30 in a leap February is February 29', () {
      expect(DateTime(2028, 2).withDayClamped(30), DateTime(2028, 2, 29));
    });

    test('a day that exists is kept', () {
      expect(DateTime(2026, 11).withDayClamped(10), DateTime(2026, 11, 10));
    });
  });

  test('daysInMonth knows February', () {
    expect(DateTime(2026, 2).daysInMonth, 28);
    expect(DateTime(2028, 2).daysInMonth, 29);
    expect(DateTime(2026, 12).daysInMonth, 31);
  });
}
