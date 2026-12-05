import 'package:collection/collection.dart';
import 'package:due_day/core/design_system/components/structure/custom_app_bar.dart';
import 'package:due_day/core/design_system/components/structure/custom_scaffold.dart';
import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/injection/injection_container.dart';
import 'package:due_day/core/l10n/l10n_extension.dart';
import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_bloc.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_load_state.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_state.dart';
import 'package:due_day/features/categories/presentation/utils/category_l10n_extension.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_filter.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_history_bloc.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_history_event.dart';
import 'package:due_day/features/transactions/presentation/bloc/transaction_history_state.dart';
import 'package:due_day/features/transactions/presentation/utils/transaction_failure_extension.dart';
import 'package:due_day/features/transactions/presentation/widgets/bottom_sheets/filter_option_sheet.dart';
import 'package:due_day/features/transactions/presentation/widgets/bottom_sheets/transaction_details_bottom_sheet.dart';
import 'package:due_day/features/transactions/presentation/widgets/filter/transaction_filter_bar.dart';
import 'package:due_day/features/transactions/presentation/widgets/list/transaction_history_list.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// The Transactions tab (TRX-005): the history is the main screen.
class TransactionHistoryPage extends StatelessWidget {
  /// Filters to open with, e.g. from Home's uncategorized warning
  /// (DSH-012). Null opens on the current month.
  final TransactionFilter? presetFilter;

  const TransactionHistoryPage({this.presetFilter, super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) =>
          sl<TransactionHistoryBloc>()
            ..add(TransactionHistoryLoadRequested(preset: presetFilter)),
      child: _HistoryView(presetFilter: presetFilter),
    );
  }
}

// Keys of the "no filter" and "Uncategorized" rows of the option sheets.
const String _allKey = '';
const String _uncategorizedKey = '__uncategorized__';

class _HistoryView extends StatefulWidget {
  final TransactionFilter? presetFilter;

  const _HistoryView({required this.presetFilter});

  @override
  State<_HistoryView> createState() => _HistoryViewState();
}

class _HistoryViewState extends State<_HistoryView> {
  late final TextEditingController _searchController = TextEditingController(
    text: widget.presetFilter?.query ?? '',
  );

  @override
  void didUpdateWidget(covariant _HistoryView oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Home opened the tab again with another preset (a new object each time).
    final preset = widget.presetFilter;
    if (preset != null && !identical(preset, oldWidget.presetFilter)) {
      _searchController.text = preset.query;
      context.read<TransactionHistoryBloc>().add(
        TransactionHistoryPresetApplied(preset),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.typography;

    return CustomScaffold(
      appBar: CustomAppBar(titleText: l10n.navTrans),
      body: SafeArea(
        child: BlocBuilder<CategoryLoadBloc, CategoryLoadState>(
          builder: (context, categoryState) {
            final categories = categoryState is CategoryLoaded
                ? categoryState.categories
                : <CategoryEntity>[];

            return BlocBuilder<AccountLoadBloc, AccountLoadState>(
              builder: (context, accountState) {
                final accounts = accountState is AccountLoaded
                    ? accountState.activeAccounts
                    : <AccountEntity>[];

                return BlocBuilder<
                  TransactionHistoryBloc,
                  TransactionHistoryState
                >(
                  builder: (context, state) {
                    if (state is TransactionHistoryError) {
                      return Center(
                        child: Text(
                          state.failure.toLocalizedString(context),
                          style: typography.body.medium,
                        ),
                      );
                    }
                    if (state is! TransactionHistoryLoaded) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    return Column(
                      children: [
                        TransactionFilterBar(
                          filter: state.filter,
                          isFiltered: state.isFiltered,
                          categoryLabel: _categoryLabel(
                            state.filter,
                            categories,
                          ),
                          accountLabel: accounts
                              .firstWhereOrNull(
                                (a) => a.id == state.filter.accountId,
                              )
                              ?.name,
                          searchController: _searchController,
                          onMonthChanged: (month) =>
                              _bloc.add(TransactionHistoryMonthChanged(month)),
                          onTypeChanged: (type) =>
                              _bloc.add(TransactionHistoryTypeChanged(type)),
                          onCategoryTap: () =>
                              _pickCategory(state.filter, categories),
                          onAccountTap: () =>
                              _pickAccount(state.filter, accounts),
                          onQueryChanged: (query) =>
                              _bloc.add(TransactionHistoryQueryChanged(query)),
                          onClear: _clear,
                        ),
                        Expanded(
                          child: state.transactions.isEmpty
                              ? _EmptyState(onClear: _clear)
                              : TransactionHistoryList(
                                  key: ValueKey(state.filter),
                                  transactions: state.transactions,
                                  categories: categories,
                                  onTransactionTap: _openTransactionDetails,
                                ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        ),
      ),
    );
  }

  TransactionHistoryBloc get _bloc => context.read<TransactionHistoryBloc>();

  void _clear() {
    _searchController.clear();
    _bloc.add(const TransactionHistoryFiltersCleared());
  }

  String? _categoryLabel(
    TransactionFilter filter,
    List<CategoryEntity> categories,
  ) {
    if (filter.uncategorizedOnly) return context.l10n.dashboardUncategorized;
    final category = categories.firstWhereOrNull(
      (c) => c.id == filter.categoryId,
    );
    return category == null ? null : context.l10n.categoryDisplayName(category);
  }

  Future<void> _pickCategory(
    TransactionFilter filter,
    List<CategoryEntity> categories,
  ) async {
    final l10n = context.l10n;
    final key = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FilterOptionSheet(
        title: l10n.categoriesTitle,
        selectedKey: filter.uncategorizedOnly
            ? _uncategorizedKey
            : (filter.categoryId ?? _allKey),
        options: [
          FilterOption(key: _allKey, label: l10n.transactionsAllCategories),
          FilterOption(
            key: _uncategorizedKey,
            label: l10n.dashboardUncategorized,
          ),
          for (final c in categories)
            FilterOption(key: c.id, label: l10n.categoryDisplayName(c)),
        ],
      ),
    );
    if (key == null || !mounted) return;
    _bloc.add(
      TransactionHistoryCategoryChanged(
        categoryId: key == _allKey || key == _uncategorizedKey ? null : key,
        uncategorizedOnly: key == _uncategorizedKey,
      ),
    );
  }

  Future<void> _pickAccount(
    TransactionFilter filter,
    List<AccountEntity> accounts,
  ) async {
    final l10n = context.l10n;
    final key = await showModalBottomSheet<String>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => FilterOptionSheet(
        title: l10n.accountsTitle,
        selectedKey: filter.accountId ?? _allKey,
        options: [
          FilterOption(key: _allKey, label: l10n.transactionsAllAccounts),
          for (final a in accounts) FilterOption(key: a.id, label: a.name),
        ],
      ),
    );
    if (key == null || !mounted) return;
    _bloc.add(TransactionHistoryAccountChanged(key == _allKey ? null : key));
  }

  void _openTransactionDetails(TransactionEntity transaction) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (context) =>
          TransactionDetailsBottomSheet(transaction: transaction),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final VoidCallback onClear;

  const _EmptyState({required this.onClear});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.typography;

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.transactionsEmpty, style: typography.body.medium),
          TextButton(
            onPressed: onClear,
            child: Text(l10n.transactionsClearFilters),
          ),
        ],
      ),
    );
  }
}
