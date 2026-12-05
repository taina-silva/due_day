import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/utils/app_constants.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:flutter/material.dart';

/// "N uncategorized" warning that opens the filtered list (DSH-012).
class UncategorizedBanner extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const UncategorizedBanner({
    required this.label,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final spacing = context.spacing;
    final radius = context.radius;
    final warning = context.colors.system.warning;

    return Material(
      color: warning.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(radius.extraLarge),
      child: InkWell(
        borderRadius: BorderRadius.circular(radius.extraLarge),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: AppConstants.minTouchTarget.scale,
          ),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.mediumLarge.width,
              vertical: spacing.medium.height,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.label_off_outlined,
                  color: context.onSurfaceColor,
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
                Icon(
                  Icons.chevron_right_rounded,
                  color: context.onSurfaceColor,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
