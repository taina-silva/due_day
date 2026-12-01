import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/l10n_extension.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The user's choice in [ImportMatchBottomSheet]; dismissing the sheet
/// returns null instead and changes nothing.
class ImportMatchSelection {
  /// The chosen candidate, or null for "Not this one" (IMP-016).
  final TransactionEntity? candidate;

  const ImportMatchSelection(this.candidate);
}

/// Lists the scheduled bills an imported line may be paying, plus "Not this
/// one" (IMP-016).
class ImportMatchBottomSheet extends StatelessWidget {
  final List<TransactionEntity> candidates;
  final String? selectedId;

  const ImportMatchBottomSheet({
    required this.candidates,
    required this.selectedId,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;
    final l10n = context.l10n;
    final currency = NumberFormat.simpleCurrency(locale: context.localeString);
    final date = DateFormat.yMd(context.localeString);

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: spacing.mediumLarge.height),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.symmetric(
                horizontal: spacing.largeExtraLarge.width,
              ),
              child: Text(
                l10n.statementImportMatchSheetTitle,
                style: typography.title.large.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            SizedBox(height: spacing.medium.height),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: [
                  for (final candidate in candidates)
                    ListTile(
                      key: Key('import_match_${candidate.id}'),
                      minTileHeight: 44.height,
                      leading: Icon(
                        candidate.id == selectedId
                            ? Icons.radio_button_checked
                            : Icons.radio_button_unchecked,
                        color: colors.resource.primary,
                      ),
                      title: Text(
                        candidate.notes?.isNotEmpty == true
                            ? candidate.notes!
                            : l10n.defaultTransaction,
                        style: typography.body.large,
                      ),
                      subtitle: Text(
                        [
                          currency.format(candidate.amount),
                          if (candidate.dueDate != null)
                            date.format(candidate.dueDate!),
                        ].join(' · '),
                        style: typography.label.medium,
                      ),
                      onTap: () => Navigator.pop(
                        context,
                        ImportMatchSelection(candidate),
                      ),
                    ),
                  ListTile(
                    key: const Key('import_match_none'),
                    minTileHeight: 44.height,
                    leading: Icon(
                      selectedId == null
                          ? Icons.radio_button_checked
                          : Icons.radio_button_unchecked,
                      color: colors.resource.primary,
                    ),
                    title: Text(
                      l10n.statementImportMatchNotThis,
                      style: typography.body.large,
                    ),
                    onTap: () => Navigator.pop(
                      context,
                      const ImportMatchSelection(null),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
