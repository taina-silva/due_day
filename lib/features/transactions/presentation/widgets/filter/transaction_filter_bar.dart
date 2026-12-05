import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/l10n_extension.dart';
import 'package:due_day/core/utils/app_constants.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_filter.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Month stepper, search, and filter chips of the Transactions tab
/// (TRX-006, TRX-007).
class TransactionFilterBar extends StatelessWidget {
  final TransactionFilter filter;
  final bool isFiltered;
  final String? categoryLabel;
  final String? accountLabel;
  final TextEditingController searchController;

  /// Null means "All months".
  final ValueChanged<DateTime?> onMonthChanged;
  final ValueChanged<TransactionType?> onTypeChanged;
  final VoidCallback onCategoryTap;
  final VoidCallback onAccountTap;
  final ValueChanged<String> onQueryChanged;
  final VoidCallback onClear;

  const TransactionFilterBar({
    required this.filter,
    required this.isFiltered,
    required this.categoryLabel,
    required this.accountLabel,
    required this.searchController,
    required this.onMonthChanged,
    required this.onTypeChanged,
    required this.onCategoryTap,
    required this.onAccountTap,
    required this.onQueryChanged,
    required this.onClear,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;

    final hasCategory = filter.categoryId != null || filter.uncategorizedOnly;

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: spacing.largeExtraLarge.width),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MonthStepper(month: filter.month, onChanged: onMonthChanged),
          SizedBox(height: spacing.small.height),
          TextField(
            controller: searchController,
            onChanged: onQueryChanged,
            textInputAction: TextInputAction.search,
            decoration: InputDecoration(
              hintText: l10n.transactionsSearchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              isDense: true,
            ),
          ),
          SizedBox(height: spacing.small.height),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: l10n.all,
                  isSelected: filter.type == null,
                  onTap: () => onTypeChanged(null),
                ),
                SizedBox(width: spacing.small.width),
                _FilterChip(
                  label: l10n.income,
                  isSelected: filter.type == TransactionType.income,
                  onTap: () => onTypeChanged(TransactionType.income),
                ),
                SizedBox(width: spacing.small.width),
                _FilterChip(
                  label: l10n.expense,
                  isSelected: filter.type == TransactionType.expense,
                  onTap: () => onTypeChanged(TransactionType.expense),
                ),
                SizedBox(width: spacing.small.width),
                _FilterChip(
                  label: categoryLabel ?? l10n.category,
                  icon: Icons.category_outlined,
                  isSelected: hasCategory,
                  onTap: onCategoryTap,
                ),
                SizedBox(width: spacing.small.width),
                _FilterChip(
                  label: accountLabel ?? l10n.transactionsFilterAccount,
                  icon: Icons.account_balance_wallet_outlined,
                  isSelected: filter.accountId != null,
                  onTap: onAccountTap,
                ),
              ],
            ),
          ),
          if (isFiltered)
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: onClear,
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: Text(l10n.transactionsClearFilters),
              ),
            ),
        ],
      ),
    );
  }
}

class _MonthStepper extends StatelessWidget {
  final DateTime? month;
  final ValueChanged<DateTime?> onChanged;

  const _MonthStepper({required this.month, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.typography;
    final sizes = context.sizes;
    final minTarget = BoxConstraints(
      minWidth: AppConstants.minTouchTarget.scale,
      minHeight: AppConstants.minTouchTarget.scale,
    );
    final current = month;

    final title = current == null
        ? l10n.transactionsAllMonths
        : toBeginningOfSentenceCase(
            DateFormat.yMMMM(context.localeString).format(current),
            context.localeString,
          );

    return Row(
      children: [
        IconButton(
          constraints: minTarget,
          tooltip: l10n.dashboardPreviousMonth,
          icon: Icon(Icons.chevron_left_rounded, size: sizes.iconMedium.scale),
          onPressed: current == null
              ? null
              : () => onChanged(DateTime(current.year, current.month - 1)),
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
          onPressed: current == null
              ? null
              : () => onChanged(DateTime(current.year, current.month + 1)),
        ),
        TextButton(
          onPressed: () => onChanged(current == null ? DateTime.now() : null),
          child: Text(
            current == null
                ? l10n.transactionsThisMonth
                : l10n.transactionsAllMonths,
          ),
        ),
      ],
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final IconData? icon;

  const _FilterChip({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final radius = context.radius;
    final typography = context.typography;

    final baseColor = colors.resource.primary;
    final textColor = isSelected ? baseColor : context.onSurfaceVariantColor;

    return Semantics(
      button: true,
      selected: isSelected,
      child: InkWell(
        borderRadius: BorderRadius.circular(radius.medium),
        onTap: onTap,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: AppConstants.minTouchTarget.scale,
          ),
          child: Container(
            alignment: Alignment.center,
            padding: EdgeInsets.symmetric(
              horizontal: spacing.medium.width,
              vertical: spacing.small.height,
            ),
            decoration: BoxDecoration(
              color: isSelected
                  ? baseColor.withValues(alpha: 0.15)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(radius.medium),
              border: Border.all(
                color: isSelected ? baseColor : colors.resource.neutral,
                width: context.stroke.medium,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) ...[
                  Icon(icon, size: 16.scale, color: textColor),
                  SizedBox(width: spacing.extraSmall.width),
                ],
                Text(
                  label,
                  style: typography.body.small.copyWith(
                    color: textColor,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
