import 'package:due_day/core/design_system/components/form_fields/app_text_field.dart';
import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/l10n/l10n_extension.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/presentation/utils/category_l10n_extension.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/presentation/widgets/form/transaction_repeat_selector.dart';
import 'package:due_day/features/transactions/presentation/widgets/shared/selection_field_widget.dart';
import 'package:due_day/features/transactions/presentation/widgets/shared/toggle_field_widget.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// The fields under the amount of the manual form, in the order of TRX-008:
/// description, category, account, date, Paid, repeat, and "More options"
/// (notes).
class TransactionFormFields extends StatelessWidget {
  final DateTime selectedDate;
  final CategoryEntity? selectedCategory;
  final AccountEntity? selectedAccount;
  final bool isPaid;
  final TransactionFrequency selectedRepeat;
  final TextEditingController descriptionController;
  final FocusNode descriptionFocusNode;
  final TextEditingController notesController;
  final bool moreOptionsInitiallyExpanded;
  final AppLocalizations l10n;

  final VoidCallback onDescriptionDone;
  final VoidCallback onSelectDate;
  final VoidCallback onSelectCategory;
  final VoidCallback onSelectAccount;
  final ValueChanged<bool> onIsPaidChanged;
  final ValueChanged<TransactionFrequency> onRepeatChanged;

  const TransactionFormFields({
    required this.selectedDate,
    required this.isPaid,
    required this.selectedRepeat,
    required this.descriptionController,
    required this.descriptionFocusNode,
    required this.notesController,
    required this.l10n,
    required this.onDescriptionDone,
    required this.onSelectDate,
    required this.onSelectCategory,
    required this.onSelectAccount,
    required this.onIsPaidChanged,
    required this.onRepeatChanged,
    super.key,
    this.selectedCategory,
    this.selectedAccount,
    this.moreOptionsInitiallyExpanded = false,
  });

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;

    return Column(
      children: [
        AppTextField(
          controller: descriptionController,
          focusNode: descriptionFocusNode,
          label: l10n.transactionsDescriptionLabel,
          hintText: l10n.transactionsDescriptionHint,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.sentences,
          validator: (value) => (value ?? '').trim().isEmpty
              ? l10n.transactionsDescriptionRequired
              : null,
          onFieldSubmitted: (_) => onDescriptionDone(),
        ),
        SizedBox(height: spacing.medium.height),
        TransactionSelectionField(
          label: l10n.transactionsCategory,
          value:
              l10n.categoryDisplayNameOrNull(selectedCategory) ??
              l10n.transactionsSelectCategory,
          icon: Icons.category_outlined,
          onTap: onSelectCategory,
        ),
        SizedBox(height: spacing.medium.height),
        TransactionSelectionField(
          label: l10n.transactionsAccountLabel,
          value: _formatAccountName(selectedAccount, l10n),
          icon: Icons.account_balance_wallet_outlined,
          onTap: onSelectAccount,
        ),
        SizedBox(height: spacing.medium.height),
        TransactionSelectionField(
          label: l10n.transactionsDate,
          value: DateFormat.yMd(context.localeString).format(selectedDate),
          icon: Icons.calendar_today_rounded,
          onTap: onSelectDate,
        ),
        SizedBox(height: spacing.medium.height),
        TransactionToggleField(
          label: l10n.transactionsPaidStatus,
          valueLabel: l10n.transactionsPaid,
          isOn: isPaid,
          onChanged: onIsPaidChanged,
        ),
        SizedBox(height: spacing.medium.height),
        _SectionLabel(l10n.transactionsRepeat),
        SizedBox(height: spacing.small.height),
        TransactionRepeatSelector(
          selected: selectedRepeat,
          onChanged: onRepeatChanged,
        ),
        SizedBox(height: spacing.medium.height),
        _MoreOptions(
          title: l10n.transactionsMoreOptions,
          initiallyExpanded: moreOptionsInitiallyExpanded,
          child: AppTextField(
            controller: notesController,
            label: l10n.transactionsNotesLabel,
            hintText: l10n.transactionsNotesHint,
            textInputAction: TextInputAction.done,
            maxLines: 3,
          ),
        ),
      ],
    );
  }

  String _formatAccountName(AccountEntity? account, AppLocalizations l10n) {
    if (account == null) return l10n.transactionsSelectAccount;
    if (account.deletedAt != null) {
      return '${account.name} ${l10n.accountsDeleted}';
    }
    return account.name;
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;

  const _SectionLabel(this.text);

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: context.typography.label.small.copyWith(
          color: context.colors.resource.secondary,
        ),
      ),
    );
  }
}

/// A collapsed-by-default section (TRX-008). The header keeps a 44x44 touch
/// target.
class _MoreOptions extends StatelessWidget {
  final String title;
  final bool initiallyExpanded;
  final Widget child;

  const _MoreOptions({
    required this.title,
    required this.initiallyExpanded,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;

    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        tilePadding: EdgeInsets.zero,
        childrenPadding: EdgeInsets.only(bottom: spacing.medium.height),
        iconColor: colors.resource.secondary,
        collapsedIconColor: colors.resource.secondary,
        title: Text(
          title,
          style: typography.label.large.copyWith(
            color: colors.resource.secondary,
            fontWeight: FontWeight.w600,
          ),
        ),
        children: [child],
      ),
    );
  }
}
