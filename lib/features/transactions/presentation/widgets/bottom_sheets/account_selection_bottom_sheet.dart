import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/accounts/domain/entities/account_category.dart';
import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_bloc.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_state.dart';
import 'package:due_day/features/accounts/presentation/utils/account_failure_extension.dart';
import 'package:due_day/features/accounts/presentation/widgets/create_account_flow.dart';
import 'package:due_day/features/transactions/presentation/widgets/bottom_sheets/selection_cleared.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class AccountSelectionBottomSheet extends StatelessWidget {
  /// Accounts of this type are listed first; the rest stay selectable
  /// (IMP-004).
  final AccountCategory? preferredType;

  /// Adds a "+ New account" row at the end; the created account is
  /// returned as if it had been picked (IMP-018).
  final bool allowCreate;

  /// Adds a "No account" row that returns [SelectionCleared].
  final bool allowClear;

  const AccountSelectionBottomSheet({
    super.key,
    this.preferredType,
    this.allowCreate = false,
    this.allowClear = false,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;
    final radius = context.radius;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: EdgeInsets.symmetric(vertical: spacing.mediumLarge.height),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Container(
              width: 40.width,
              height: 4.height,
              decoration: BoxDecoration(
                color: colors.resource.secondary.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(radius.circle),
              ),
            ),
          ),
          SizedBox(height: spacing.large.height),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: spacing.largeExtraLarge.width,
            ),
            child: Text(
              l10n.accountsTitle,
              style: typography.title.large.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SizedBox(height: spacing.medium.height),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.6,
            ),
            child: BlocBuilder<AccountLoadBloc, AccountLoadState>(
              builder: (context, state) {
                switch (state) {
                  case AccountLoading():
                  case AccountInitial():
                    return const Center(child: CircularProgressIndicator());
                  case AccountError():
                    return Center(
                      child: Text(state.failure.toLocalizedString(context)),
                    );
                  case AccountLoaded():
                    final accounts = _sorted(state.activeAccounts);

                    if (accounts.isEmpty && !allowCreate) {
                      return Center(
                        child: Padding(
                          padding: EdgeInsets.all(
                            spacing.largeExtraLarge.height,
                          ),
                          child: Text(
                            l10n.accountsEmpty,
                            style: typography.body.medium,
                          ),
                        ),
                      );
                    }

                    return ListView.builder(
                      shrinkWrap: true,
                      padding: EdgeInsets.only(
                        bottom: spacing.largeExtraLarge.height,
                      ),
                      itemCount:
                          accounts.length +
                          (allowCreate ? 1 : 0) +
                          (allowClear ? 1 : 0),
                      itemBuilder: (context, listIndex) {
                        if (allowClear && listIndex == 0) {
                          return ListTile(
                            key: const Key('clear_account'),
                            minTileHeight: 44.height,
                            leading: Icon(
                              Icons.block_rounded,
                              color: colors.resource.secondary,
                            ),
                            title: Text(
                              l10n.transactionsNoAccount,
                              style: typography.body.large,
                            ),
                            onTap: () => Navigator.pop(
                              context,
                              const SelectionCleared(),
                            ),
                          );
                        }
                        final index = allowClear ? listIndex - 1 : listIndex;
                        if (index == accounts.length) {
                          return _buildNewAccountTile(context);
                        }
                        final acc = accounts[index];

                        return ListTile(
                          leading: Container(
                            padding: EdgeInsets.all(spacing.small.width),
                            decoration: BoxDecoration(
                              color: colors.resource.primary.withValues(
                                alpha: 0.15,
                              ),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              acc.category.icon,
                              color: colors.resource.primary,
                              size: 20.width,
                            ),
                          ),
                          title: Text(acc.name, style: typography.body.large),
                          subtitle: Text(
                            acc.category.localizedName(l10n),
                            style: typography.label.medium,
                          ),
                          onTap: () => Navigator.pop(context, acc),
                        );
                      },
                    );
                  default:
                    return const SizedBox();
                }
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNewAccountTile(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final l10n = AppLocalizations.of(context);

    return ListTile(
      key: const Key('import_new_account'),
      minTileHeight: 44.height,
      leading: Icon(Icons.add_rounded, color: colors.resource.primary),
      title: Text(
        l10n.statementImportNewAccount,
        style: typography.body.large.copyWith(
          color: colors.resource.primary,
          fontWeight: FontWeight.bold,
        ),
      ),
      onTap: () async {
        final created = await showCreateAccountSheet(
          context,
          initialCategory: preferredType,
        );
        // Cancelling returns to the picker (IMP-018).
        if (created != null && context.mounted) {
          Navigator.pop(context, created);
        }
      },
    );
  }

  List<AccountEntity> _sorted(List<AccountEntity> accounts) {
    final type = preferredType;
    if (type == null) return accounts;
    return [
      ...accounts.where((a) => a.category == type),
      ...accounts.where((a) => a.category != type),
    ];
  }
}
