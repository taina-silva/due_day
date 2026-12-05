/// Signed, rounded change from [previous] to [current] in percent (DSH-009).
///
/// Null when [previous] is null or 0: there is nothing to compare with.
int? percentChange(double current, double? previous) {
  if (previous == null || previous <= 0) return null;
  return ((current - previous) / previous * 100).round();
}
