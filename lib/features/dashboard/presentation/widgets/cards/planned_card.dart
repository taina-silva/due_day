import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:flutter/material.dart';

/// "Planned by month end: R$ X (+ R$ Y in N bills)" (DSH-010).
class PlannedCard extends StatelessWidget {
  final String label;

  const PlannedCard({required this.label, super.key});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final spacing = context.spacing;
    final radius = context.radius;
    final colors = context.colors;

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(spacing.mediumLarge.width),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(radius.extraLarge),
      ),
      child: Row(
        children: [
          Icon(
            Icons.event_available_rounded,
            color: colors.resource.primary,
            size: context.sizes.iconMedium.scale,
          ),
          SizedBox(width: spacing.mediumLarge.width),
          Expanded(
            child: Text(
              label,
              style: typography.body.medium.copyWith(
                fontWeight: FontWeight.w600,
                color: context.onSurfaceColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
