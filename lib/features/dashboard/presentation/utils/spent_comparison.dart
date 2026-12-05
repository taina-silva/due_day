import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/features/dashboard/domain/utils/percent_change.dart';
import 'package:intl/intl.dart';

/// Localized name of [month] (e.g. "September").
String monthName(DateTime month, String localeStr) {
  return toBeginningOfSentenceCase(
    DateFormat.MMMM(localeStr).format(month),
    localeStr,
  );
}

/// "↑ N% vs the previous month", "↓ N% vs …" or "Same as …" (DSH-009).
///
/// Null when [previous] is null or 0: there is nothing to compare with.
String? spentComparisonLabel(
  AppLocalizations l10n, {
  required double current,
  required double? previous,
  required DateTime month,
  required String localeStr,
}) {
  final change = percentChange(current, previous);
  if (change == null) return null;
  final previousMonth = monthName(
    DateTime(month.year, month.month - 1),
    localeStr,
  );
  if (change == 0) return l10n.dashboardVsSame(previousMonth);
  if (change > 0) return l10n.dashboardVsUp(change, previousMonth);
  return l10n.dashboardVsDown(change.abs(), previousMonth);
}
