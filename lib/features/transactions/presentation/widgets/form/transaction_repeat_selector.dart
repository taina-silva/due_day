import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/l10n_extension.dart';
import 'package:due_day/core/utils/app_constants.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:flutter/material.dart';

/// The repeat choices of the manual form (TRX-011): doesn't repeat,
/// monthly, yearly.
class TransactionRepeatSelector extends StatelessWidget {
  static const List<TransactionFrequency> options = [
    TransactionFrequency.none,
    TransactionFrequency.monthly,
    TransactionFrequency.yearly,
  ];

  final TransactionFrequency selected;
  final ValueChanged<TransactionFrequency> onChanged;

  const TransactionRepeatSelector({
    required this.selected,
    required this.onChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final l10n = context.l10n;

    String labelOf(TransactionFrequency frequency) => switch (frequency) {
      TransactionFrequency.monthly => l10n.transactionsRepeatMonthly,
      TransactionFrequency.yearly => l10n.transactionsRepeatYearly,
      _ => l10n.transactionsRepeatNone,
    };

    return Row(
      children: [
        for (final option in options) ...[
          if (option != options.first) SizedBox(width: spacing.small.width),
          Expanded(
            child: _RepeatItem(
              label: labelOf(option),
              isSelected: selected == option,
              onTap: () => onChanged(option),
            ),
          ),
        ],
      ],
    );
  }
}

class _RepeatItem extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _RepeatItem({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final typography = context.typography;
    final radius = context.radius;

    return Semantics(
      button: true,
      selected: isSelected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          constraints: BoxConstraints(minHeight: AppConstants.minTouchTarget.h),
          padding: EdgeInsets.symmetric(
            vertical: spacing.medium.height,
            horizontal: spacing.small.width,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? colors.resource.primary.withValues(alpha: 0.1)
                : colors.lightSurface,
            borderRadius: BorderRadius.circular(radius.medium),
            border: Border.all(
              color: isSelected
                  ? colors.resource.primary
                  : colors.resource.secondary.withValues(alpha: 0.1),
              width: context.stroke.small,
            ),
          ),
          child: Center(
            child: Text(
              label,
              textAlign: TextAlign.center,
              style: typography.label.small.copyWith(
                color: isSelected
                    ? colors.resource.primary
                    : colors.resource.secondary,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
