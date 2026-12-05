import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Month selector (DSH-001): previous / month and year / next.
class DashboardMonthHeader extends StatelessWidget {
  final DateTime month;
  final String localeStr;
  final ValueChanged<DateTime> onMonthChanged;

  const DashboardMonthHeader({
    required this.month,
    required this.localeStr,
    required this.onMonthChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final typography = context.typography;
    final sizes = context.sizes;

    final title = toBeginningOfSentenceCase(
      DateFormat.yMMMM(localeStr).format(month),
      localeStr,
    );
    final minTarget = BoxConstraints(
      minWidth: sizes.buttonMedium.scale,
      minHeight: sizes.buttonMedium.scale,
    );

    return Row(
      children: [
        IconButton(
          constraints: minTarget,
          tooltip: l10n.dashboardPreviousMonth,
          icon: Icon(Icons.chevron_left_rounded, size: sizes.iconMedium.scale),
          onPressed: () =>
              onMonthChanged(DateTime(month.year, month.month - 1)),
        ),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(
              title,
              style: typography.title.medium,
              textAlign: TextAlign.center,
            ),
          ),
        ),
        IconButton(
          constraints: minTarget,
          tooltip: l10n.dashboardNextMonth,
          icon: Icon(Icons.chevron_right_rounded, size: sizes.iconMedium.scale),
          onPressed: () =>
              onMonthChanged(DateTime(month.year, month.month + 1)),
        ),
      ],
    );
  }
}
