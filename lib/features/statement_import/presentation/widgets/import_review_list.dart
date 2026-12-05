import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/l10n_extension.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/statement_import/domain/entities/import_review_item.dart';
import 'package:due_day/features/statement_import/presentation/widgets/import_review_item_tile.dart';
import 'package:flutter/material.dart';

class ImportReviewList extends StatelessWidget {
  final List<ImportReviewItem> items;
  final void Function(int index) onToggleSelected;
  final void Function(int index) onTapCategory;
  final void Function(int index) onTapMatch;

  const ImportReviewList({
    required this.items,
    required this.onToggleSelected,
    required this.onTapCategory,
    required this.onTapMatch,
    super.key,
  });

  /// Selected new items that still need a category. A match counts as
  /// categorized: it pays a scheduled bill that already has one (IMP-013).
  static bool needsCategory(ImportReviewItem item) =>
      item.isNew &&
      item.selectedForImport &&
      item.categoryId == null &&
      item.matchedTransactionId == null;

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final spacing = context.spacing;
    final l10n = context.l10n;

    // Original indices are kept: bloc events address items by index.
    final uncategorized = <int>[];
    final categorized = <int>[];
    final duplicates = <int>[];
    for (var i = 0; i < items.length; i++) {
      if (!items[i].isNew) {
        duplicates.add(i);
      } else if (needsCategory(items[i])) {
        uncategorized.add(i);
      } else {
        categorized.add(i);
      }
    }

    Widget header(String text) => Padding(
      padding: EdgeInsets.only(
        top: spacing.medium.height,
        bottom: spacing.small.height,
      ),
      child: Text(
        text,
        style: typography.title.small.copyWith(fontWeight: FontWeight.bold),
      ),
    );

    Widget tile(String prefix, int index) => ImportReviewItemTile(
      key: ValueKey('${prefix}_$index'),
      item: items[index],
      onToggleSelected: () => onToggleSelected(index),
      onTapCategory: () => onTapCategory(index),
      onTapMatch: () => onTapMatch(index),
    );

    return ListView(
      padding: EdgeInsets.all(spacing.medium.width),
      children: [
        if (uncategorized.isNotEmpty) ...[
          header(
            l10n.statementImportSectionUncategorized(uncategorized.length),
          ),
          for (final index in uncategorized) tile('uncategorized', index),
        ],
        if (categorized.isNotEmpty) ...[
          header(l10n.statementImportSectionCategorized(categorized.length)),
          for (final index in categorized) tile('categorized', index),
        ],
        if (duplicates.isNotEmpty) ...[
          header(l10n.statementImportSectionDuplicate(duplicates.length)),
          for (final index in duplicates)
            ImportReviewItemTile(
              key: ValueKey('duplicate_$index'),
              item: items[index],
            ),
        ],
      ],
    );
  }
}
