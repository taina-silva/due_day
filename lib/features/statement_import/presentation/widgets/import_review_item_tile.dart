import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/l10n/l10n_extension.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/categories/domain/entities/system_categories.dart';
import 'package:due_day/features/statement_import/domain/entities/import_review_item.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class ImportReviewItemTile extends StatelessWidget {
  final ImportReviewItem item;
  final VoidCallback? onToggleSelected;
  final VoidCallback? onTapCategory;
  final VoidCallback? onTapMatch;

  const ImportReviewItemTile({
    required this.item,
    this.onToggleSelected,
    this.onTapCategory,
    this.onTapMatch,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;
    final radius = context.radius;
    final l10n = context.l10n;

    final parsed = item.parsed;
    final isExpense = parsed.amount < 0;
    final isAlreadyImported = item.status == ImportReviewStatus.alreadyImported;
    final amountColor = isAlreadyImported
        ? colors.resource.secondary
        : (isExpense ? colors.system.error : colors.system.success);

    return Opacity(
      opacity: isAlreadyImported ? 0.5 : 1.0,
      child: Container(
        padding: EdgeInsets.all(spacing.medium.width),
        margin: EdgeInsets.only(bottom: spacing.small.height),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(radius.medium),
        ),
        child: Row(
          children: [
            if (!isAlreadyImported)
              Checkbox(
                value: item.selectedForImport,
                onChanged: onToggleSelected == null
                    ? null
                    : (_) => onToggleSelected!(),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Full memo, wrapped: the user needs the whole
                  // description to pick a category.
                  Text(
                    parsed.memo.isNotEmpty
                        ? parsed.memo
                        : l10n.defaultTransaction,
                    style: typography.body.medium.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    softWrap: true,
                  ),
                  SizedBox(height: spacing.extraSmall.height),
                  Text(
                    DateFormat.yMd(context.localeString).format(parsed.date),
                    style: typography.label.small.copyWith(
                      color: colors.resource.secondary,
                    ),
                  ),
                  if (!isAlreadyImported) ...[
                    SizedBox(height: spacing.extraSmall.height),
                    GestureDetector(
                      onTap: onTapCategory,
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: spacing.small.width,
                          vertical: 2.height,
                        ),
                        decoration: BoxDecoration(
                          color: colors.resource.primary.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(radius.circle),
                        ),
                        child: Text(
                          _categoryLabel(l10n),
                          style: typography.label.small.copyWith(
                            color: colors.resource.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                    if (item.matchCandidates.isNotEmpty)
                      _buildMatchChip(context),
                  ],
                ],
              ),
            ),
            SizedBox(width: spacing.medium.width),
            Text(
              '${isExpense ? '-' : '+'}${NumberFormat.simpleCurrency(locale: context.localeString).format(parsed.amount.abs())}',
              style: typography.body.large.copyWith(
                color: amountColor,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// "Pays [bill] · [due date]" for a linked candidate, or a hint to link
  /// one (IMP-015, IMP-016). Keeps a 44x44 touch target.
  Widget _buildMatchChip(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;
    final radius = context.radius;
    final l10n = context.l10n;

    final matched = item.matchedTransaction;
    final label = matched == null
        ? l10n.statementImportMatchNone
        : l10n.statementImportMatchPays(
            matched.notes?.isNotEmpty == true
                ? matched.notes!
                : l10n.defaultTransaction,
            matched.dueDate == null
                ? ''
                : DateFormat.yMd(context.localeString).format(matched.dueDate!),
          );
    final color = matched == null
        ? colors.resource.secondary
        : colors.resource.primary;

    return InkWell(
      key: const Key('import_match_chip'),
      onTap: onTapMatch,
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: 44.height, minWidth: 44.width),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Container(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.small.width,
              vertical: 2.height,
            ),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(radius.circle),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.link_rounded, size: 14.scale, color: color),
                SizedBox(width: spacing.extraSmall.width),
                Flexible(
                  child: Text(
                    label,
                    style: typography.label.small.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// System categories are named from their kind (CAT-002), including the
  /// pre-selected *Ignored* (IMP-008).
  String _categoryLabel(AppLocalizations l10n) {
    switch (item.categoryId) {
      case SystemCategories.investmentId:
        return l10n.categoriesSystemInvestment;
      case SystemCategories.ignoredId:
        return l10n.categoriesSystemIgnored;
    }
    return item.categoryName ?? l10n.statementImportSelectCategory;
  }
}
