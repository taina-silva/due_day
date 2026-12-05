import 'package:collection/collection.dart';
import 'package:due_day/core/design_system/components/structure/custom_scaffold.dart';
import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/l10n/l10n_extension.dart';
import 'package:due_day/core/utils/extensions/month_extension.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_state.dart';
import 'package:due_day/features/categories/presentation/utils/category_l10n_extension.dart';
import 'package:due_day/features/dashboard/domain/entities/dashboard_summary.dart';
import 'package:due_day/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:due_day/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:due_day/features/dashboard/presentation/bloc/dashboard_state.dart';
import 'package:due_day/features/dashboard/presentation/pages/category_detail_page.dart';
import 'package:due_day/features/dashboard/presentation/utils/dashboard_failure_extension.dart';
import 'package:due_day/features/dashboard/presentation/utils/spent_comparison.dart';
import 'package:due_day/features/dashboard/presentation/widgets/cards/due_item_card.dart';
import 'package:due_day/features/dashboard/presentation/widgets/cards/planned_card.dart';
import 'package:due_day/features/dashboard/presentation/widgets/cards/spent_card.dart';
import 'package:due_day/features/dashboard/presentation/widgets/cards/summary_card.dart';
import 'package:due_day/features/dashboard/presentation/widgets/cards/uncategorized_banner.dart';
import 'package:due_day/features/dashboard/presentation/widgets/dashboard_app_bar.dart';
import 'package:due_day/features/dashboard/presentation/widgets/dashboard_month_header.dart';
import 'package:due_day/features/dashboard/presentation/widgets/spending/category_spending_list.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_entity.dart';
import 'package:due_day/features/transactions/domain/entities/transaction_filter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  @override
  void initState() {
    super.initState();

    context.read<DashboardBloc>().add(const DashboardLoadRequested());
  }

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;

    final l10n = AppLocalizations.of(context);

    return CustomScaffold(
      appBar: DashboardAppBar(titleText: l10n.dashboardMonthlySummary),
      body: SafeArea(
        child: BlocBuilder<DashboardBloc, DashboardState>(
          builder: (context, state) {
            if (state is DashboardLoading || state is DashboardInitial) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state is DashboardError) {
              return Center(
                child: Text(
                  state.failure.toLocalizedString(context),
                  style: typography.body.medium.copyWith(
                    color: context.onSurfaceColor,
                  ),
                  textAlign: TextAlign.center,
                ),
              );
            }

            if (state is DashboardLoaded) {
              return BlocBuilder<CategoryLoadBloc, CategoryLoadState>(
                builder: (context, categoryState) {
                  final categories = categoryState is CategoryLoaded
                      ? categoryState.categories
                      : <CategoryEntity>[];
                  return _HomeContent(
                    summary: state.summary,
                    categories: categories,
                  );
                },
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }
}

/// Home sections by month kind (DSH-008).
class _HomeContent extends StatelessWidget {
  final DashboardSummary summary;
  final List<CategoryEntity> categories;

  const _HomeContent({required this.summary, required this.categories});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;
    final l10n = context.l10n;
    final localeStr = context.localeString;
    final currency = NumberFormat.simpleCurrency(locale: localeStr);

    final kind = summary.monthKind;
    final showTotals = kind != MonthKind.future;
    final showPlanned = kind != MonthKind.past;
    final showUncategorized = showTotals && summary.uncategorizedCount > 0;
    final showDues = kind == MonthKind.current;

    final comparison = spentComparisonLabel(
      l10n,
      current: summary.spent,
      previous: summary.previousSpent,
      month: summary.month,
      localeStr: localeStr,
    );

    final plannedLabel = summary.plannedPendingCount > 0
        ? l10n.dashboardPlannedWithBills(
            currency.format(summary.planned),
            currency.format(summary.plannedPendingAmount),
            summary.plannedPendingCount,
          )
        : l10n.dashboardPlanned(currency.format(summary.planned));

    return ListView(
      padding: EdgeInsets.fromLTRB(
        spacing.largeExtraLarge.width,
        0,
        spacing.largeExtraLarge.width,
        spacing.safeBottomNav.height,
      ),
      children: [
        SizedBox(height: spacing.medium.height),

        // 1. Month selector (DSH-001)
        DashboardMonthHeader(
          month: summary.month,
          localeStr: localeStr,
          onMonthChanged: (month) =>
              context.read<DashboardBloc>().add(DashboardMonthChanged(month)),
        ),
        SizedBox(height: spacing.large.height),

        // 2. Spent with comparison; Income and Invested (DSH-003…DSH-005,
        // DSH-009)
        if (showTotals) ...[
          SpentCard(
            title: l10n.dashboardSpentIn(monthName(summary.month, localeStr)),
            amount: currency.format(summary.spent),
            comparison: comparison,
          ),
          SizedBox(height: spacing.mediumLarge.height),
          Row(
            children: [
              Expanded(
                child: SummaryCard(
                  title: l10n.dashboardIncomes,
                  amount: currency.format(summary.income),
                  icon: Icons.arrow_upward_rounded,
                  color: colors.system.success,
                ),
              ),
              SizedBox(width: spacing.mediumLarge.width),
              Expanded(
                child: SummaryCard(
                  title: l10n.dashboardInvested,
                  amount: currency.format(summary.invested),
                  icon: Icons.trending_up_rounded,
                  color: colors.resource.primary,
                ),
              ),
            ],
          ),
          SizedBox(height: spacing.mediumLarge.height),
        ],

        // 3. Planned (DSH-010)
        if (showPlanned) ...[
          PlannedCard(label: plannedLabel),
          SizedBox(height: spacing.mediumLarge.height),
        ],

        // 4. Uncategorized warning (DSH-012)
        if (showUncategorized) ...[
          UncategorizedBanner(
            label: l10n.dashboardUncategorizedCount(summary.uncategorizedCount),
            onTap: () => context.go(
              '/transactions',
              extra: TransactionFilter(
                month: summary.month,
                uncategorizedOnly: true,
                // The banner counts expenses only (DSH-012).
                type: TransactionType.expense,
              ),
            ),
          ),
          SizedBox(height: spacing.mediumLarge.height),
        ],

        // 5. Spending by category (DSH-013)
        if (showTotals && summary.spendingByCategory.isNotEmpty) ...[
          SizedBox(height: spacing.medium.height),
          Text(l10n.dashboardCategorySpending, style: typography.title.medium),
          SizedBox(height: spacing.small.height),
          CategorySpendingList(
            spending: summary.spendingByCategory,
            localeStr: localeStr,
            categories: categories,
            onTap: (entry) => context.push(
              '/dashboard/category',
              extra: CategoryDetailArgs(
                month: summary.month,
                categoryId: entry.categoryId,
              ),
            ),
          ),
        ],
        if (showTotals)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              onPressed: () => context.go('/settings/categories'),
              child: Text(l10n.dashboardManageCategories),
            ),
          ),

        // 6. Upcoming dues (DSH-015)
        if (showDues) ...[
          SizedBox(height: spacing.large.height),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.dashboardUpcomingDues,
                  style: typography.title.medium,
                ),
              ),
              TextButton(
                onPressed: () => context.go('/schedule'),
                child: Text(l10n.commonSeeAll),
              ),
            ],
          ),
          SizedBox(height: spacing.medium.height),
          if (summary.upcomingDues.isEmpty)
            Text(
              l10n.dashboardNoUpcomingDues,
              style: typography.body.medium.copyWith(
                color: colors.resource.secondary,
              ),
            )
          else
            ...summary.upcomingDues.map(
              (tx) => Padding(
                padding: EdgeInsets.only(bottom: spacing.medium.height),
                child: _DueRow(
                  transaction: tx,
                  categories: categories,
                  currency: currency,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

class _DueRow extends StatelessWidget {
  final TransactionEntity transaction;
  final List<CategoryEntity> categories;
  final NumberFormat currency;

  const _DueRow({
    required this.transaction,
    required this.categories,
    required this.currency,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final today = DateTime.now().dayOnly;
    final days = transaction.dueDate!.dayOnly.difference(today).inDays;
    final status = switch (days) {
      < 0 => l10n.dashboardDueOverdue,
      0 => l10n.dashboardDueToday,
      1 => l10n.dashboardDueTomorrow,
      _ => l10n.dashboardDueInDays(days),
    };

    final category = categories.firstWhereOrNull(
      (c) => c.id == transaction.category,
    );
    final title =
        transaction.displayName(
          categoryName: category == null
              ? null
              : l10n.categoryDisplayName(category),
        ) ??
        l10n.defaultTransaction;

    return DueItemCard(
      title: title,
      date: status,
      amount: currency.format(transaction.amount.abs()),
      icon: Icons.receipt_long,
      isWarning: days <= 3,
    );
  }
}
