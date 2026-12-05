import 'package:collection/collection.dart';
import 'package:due_day/core/design_system/components/structure/custom_app_bar.dart';
import 'package:due_day/core/design_system/components/structure/custom_scaffold.dart';
import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/injection/injection_container.dart';
import 'package:due_day/core/l10n/l10n_extension.dart';
import 'package:due_day/core/utils/app_constants.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_state.dart';
import 'package:due_day/features/categories/presentation/utils/category_l10n_extension.dart';
import 'package:due_day/features/categories/presentation/widgets/bottom_sheets/show_add_edit_category_sheet.dart';
import 'package:due_day/features/dashboard/domain/entities/category_detail.dart';
import 'package:due_day/features/dashboard/presentation/bloc/category_detail_bloc.dart';
import 'package:due_day/features/dashboard/presentation/bloc/category_detail_event.dart';
import 'package:due_day/features/dashboard/presentation/bloc/category_detail_state.dart';
import 'package:due_day/features/dashboard/presentation/utils/dashboard_failure_extension.dart';
import 'package:due_day/features/dashboard/presentation/utils/spent_comparison.dart';
import 'package:due_day/features/dashboard/presentation/widgets/cards/spent_card.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/presentation/widgets/bottom_sheets/transaction_details_bottom_sheet.dart';
import 'package:due_day/features/transactions/presentation/widgets/list/transaction_item.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

/// What the category detail shows: one group in one month (DSH-014).
class CategoryDetailArgs {
  final DateTime month;

  /// Null for the Uncategorized group.
  final String? categoryId;

  const CategoryDetailArgs({required this.month, required this.categoryId});
}

class CategoryDetailPage extends StatelessWidget {
  final CategoryDetailArgs args;

  const CategoryDetailPage({required this.args, super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<CategoryDetailBloc>()
        ..add(
          CategoryDetailLoadRequested(
            month: args.month,
            categoryId: args.categoryId,
          ),
        ),
      child: _CategoryDetailView(args: args),
    );
  }
}

class _CategoryDetailView extends StatelessWidget {
  final CategoryDetailArgs args;

  const _CategoryDetailView({required this.args});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final typography = context.typography;

    return BlocBuilder<CategoryLoadBloc, CategoryLoadState>(
      builder: (context, categoryState) {
        final categories = categoryState is CategoryLoaded
            ? categoryState.categories
            : <CategoryEntity>[];
        final category = categories.firstWhereOrNull(
          (c) => c.id == args.categoryId,
        );
        final title = args.categoryId == null
            ? l10n.dashboardUncategorized
            : category != null
            ? l10n.categoryDisplayName(category)
            : '';

        return CustomScaffold(
          appBar: CustomAppBar(
            titleText: title,
            actions: [
              // The Uncategorized group has no category to edit.
              if (category != null)
                IconButton(
                  tooltip: l10n.categoryDetailEdit,
                  icon: Icon(
                    Icons.edit_outlined,
                    color: context.colors.resource.primary,
                  ),
                  onPressed: () => showAddEditCategorySheet(context, category),
                ),
            ],
          ),
          body: SafeArea(
            child: BlocBuilder<CategoryDetailBloc, CategoryDetailState>(
              builder: (context, state) {
                if (state is CategoryDetailError) {
                  return Center(
                    child: Text(
                      state.failure.toLocalizedString(context),
                      style: typography.body.medium,
                      textAlign: TextAlign.center,
                    ),
                  );
                }
                if (state is CategoryDetailLoaded) {
                  return _DetailBody(
                    detail: state.detail,
                    categories: categories,
                  );
                }
                return const Center(child: CircularProgressIndicator());
              },
            ),
          ),
        );
      },
    );
  }
}

class _DetailBody extends StatelessWidget {
  final CategoryDetail detail;
  final List<CategoryEntity> categories;

  const _DetailBody({required this.detail, required this.categories});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final spacing = context.spacing;
    final typography = context.typography;
    final localeStr = context.localeString;
    final currency = NumberFormat.simpleCurrency(locale: localeStr);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        spacing.largeExtraLarge.width,
        spacing.medium.height,
        spacing.largeExtraLarge.width,
        AppConstants.bottomNavHeight +
            AppConstants.bottomSafeArea(context, padding: spacing.large.height),
      ),
      children: [
        SpentCard(
          title: l10n.dashboardSpentIn(monthName(detail.month, localeStr)),
          amount: currency.format(detail.total),
          comparison: spentComparisonLabel(
            l10n,
            current: detail.total,
            previous: detail.previousTotal,
            month: detail.month,
            localeStr: localeStr,
          ),
        ),
        SizedBox(height: spacing.large.height),
        Text(l10n.navTrans, style: typography.title.medium),
        SizedBox(height: spacing.medium.height),
        if (detail.transactions.isEmpty)
          Text(
            l10n.transactionsEmpty,
            style: typography.body.medium.copyWith(
              color: context.onSurfaceVariantColor,
            ),
          )
        else
          ...detail.transactions.map(
            (tx) => Padding(
              padding: EdgeInsets.only(bottom: spacing.medium.height),
              child: TransactionItem(
                transaction: tx,
                category: categories.firstWhereOrNull(
                  (c) => c.id == tx.category,
                ),
                onTap: () => _openDetails(context, tx),
              ),
            ),
          ),
      ],
    );
  }

  void _openDetails(BuildContext context, TransactionEntity transaction) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (_) => TransactionDetailsBottomSheet(transaction: transaction),
    );
  }
}
