import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:flutter/material.dart';

/// Spent in the month with its comparison line (DSH-009).
class SpentCard extends StatelessWidget {
  final String title;
  final String amount;

  /// "↑ 20% vs September"; null hides the line.
  final String? comparison;

  const SpentCard({
    required this.title,
    required this.amount,
    this.comparison,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final spacing = context.spacing;
    final radius = context.radius;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(spacing.large.width),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(radius.extraLarge),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: typography.label.medium.copyWith(
              color: context.onSurfaceVariantColor,
            ),
          ),
          SizedBox(height: spacing.small.height),
          Text(
            amount,
            style: typography.headline.medium.copyWith(
              fontWeight: FontWeight.bold,
              color: context.onSurfaceColor,
            ),
          ),
          if (comparison != null) ...[
            SizedBox(height: spacing.small.height),
            Text(
              comparison!,
              style: typography.body.small.copyWith(
                color: context.onSurfaceVariantColor,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
