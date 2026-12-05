import 'package:collection/collection.dart';
import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/utils/app_constants.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/presentation/utils/category_l10n_extension.dart';
import 'package:due_day/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Every spending group of the month, highest first, with amount, share and
/// a bar (DSH-013). Tapping a row opens its detail (DSH-014).
class CategorySpendingList extends StatelessWidget {
  final List<CategorySpending> spending;
  final String localeStr;
  final List<CategoryEntity> categories;
  final ValueChanged<CategorySpending> onTap;

  const CategorySpendingList({
    required this.spending,
    required this.localeStr,
    required this.categories,
    required this.onTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;
    final radius = context.radius;
    final l10n = AppLocalizations.of(context);
    final currency = NumberFormat.simpleCurrency(locale: localeStr);

    return Column(
      children: spending.map((entry) {
        final category = categories.firstWhereOrNull(
          (c) => c.id == entry.categoryId,
        );
        // Uncategorized expenses form their own group (DSH-006).
        final name = entry.categoryId == null
            ? l10n.dashboardUncategorized
            : category != null
            ? l10n.categoryDisplayName(category)
            : entry.categoryId!;
        final percent = (entry.share * 100).round();

        return InkWell(
          borderRadius: BorderRadius.circular(radius.large),
          onTap: () => onTap(entry),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              minHeight: AppConstants.minTouchTarget.scale,
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: spacing.medium.height),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          name,
                          style: typography.body.medium.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        currency.format(entry.amount),
                        style: typography.body.medium,
                      ),
                      SizedBox(width: spacing.medium.width),
                      SizedBox(
                        width: 40.width,
                        child: Text(
                          '$percent%',
                          textAlign: TextAlign.end,
                          style: typography.body.small.copyWith(
                            color: context.onSurfaceVariantColor,
                          ),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: spacing.small.height),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(radius.small),
                    child: LinearProgressIndicator(
                      value: entry.share.clamp(0.0, 1.0),
                      backgroundColor: colors.resource.neutral.withValues(
                        alpha: 0.2,
                      ),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        colors.resource.primary,
                      ),
                      minHeight: 6.scale,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
