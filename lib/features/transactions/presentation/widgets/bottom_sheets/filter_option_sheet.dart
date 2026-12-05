import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/utils/app_constants.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:flutter/material.dart';

/// One row of [FilterOptionSheet]. [key] is what the sheet returns.
class FilterOption {
  final String key;
  final String label;

  const FilterOption({required this.key, required this.label});
}

/// A plain single-choice list for a History filter (TRX-006). Pops the
/// chosen option's key; dismissing it returns null.
class FilterOptionSheet extends StatelessWidget {
  final String title;
  final List<FilterOption> options;
  final String selectedKey;

  const FilterOptionSheet({
    required this.title,
    required this.options,
    required this.selectedKey,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;
    final radius = context.radius;

    return Container(
      padding: EdgeInsets.only(
        top: spacing.medium.height,
        bottom: AppConstants.bottomSafeArea(
          context,
          padding: spacing.medium.height,
        ),
      ),
      decoration: BoxDecoration(
        color: colors.lightBackground,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(radius.extraLarge),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40.width,
              height: 4.height,
              decoration: BoxDecoration(
                color: colors.resource.neutral.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(radius.circle),
              ),
            ),
          ),
          SizedBox(height: spacing.medium.height),
          Text(
            title,
            style: typography.title.medium,
            textAlign: TextAlign.center,
          ),
          SizedBox(height: spacing.small.height),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.6,
            ),
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final option in options)
                  ListTile(
                    minTileHeight: AppConstants.minTouchTarget.scale,
                    contentPadding: EdgeInsets.symmetric(
                      horizontal: spacing.largeExtraLarge.width,
                    ),
                    selected: option.key == selectedKey,
                    title: Text(option.label),
                    trailing: option.key == selectedKey
                        ? Icon(
                            Icons.check_rounded,
                            color: colors.resource.primary,
                          )
                        : null,
                    onTap: () => Navigator.of(context).pop(option.key),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
