import 'package:due_day/core/utils/extensions/month_extension.dart';

/// The date fields a saved transaction carries (TRX-010).
typedef ResolvedTransactionDates = ({
  DateTime dueDate,
  bool paid,
  DateTime? paidDate,
});

/// Derives the stored date fields from the form's date and Paid switch
/// (TRX-010).
class ResolveTransactionDates {
  const ResolveTransactionDates();

  /// Whether the Paid switch starts on for [date]: today or earlier is paid,
  /// a future date is scheduled.
  bool defaultPaid(DateTime date, {required DateTime today}) =>
      !date.dayOnly.isAfter(today.dayOnly);

  /// Paid: `paidDate` and `dueDate` are both [date]. Not paid: `dueDate` is
  /// [date] and there is no `paidDate`.
  ResolvedTransactionDates call({required DateTime date, required bool paid}) =>
      (dueDate: date, paid: paid, paidDate: paid ? date : null);
}
