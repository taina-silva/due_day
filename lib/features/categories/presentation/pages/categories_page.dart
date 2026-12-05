import 'package:due_day/core/design_system/components/structure/custom_app_bar.dart';
import 'package:due_day/core/design_system/components/structure/custom_scaffold.dart';
import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_load_state.dart';
import 'package:due_day/features/categories/presentation/utils/category_failure_extension.dart';
import 'package:due_day/features/categories/presentation/widgets/bottom_sheets/show_add_edit_category_sheet.dart';
import 'package:due_day/features/categories/presentation/widgets/list/category_list_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class CategoriesPage extends StatelessWidget {
  final bool isSelectionMode;

  const CategoriesPage({super.key, this.isSelectionMode = false});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final l10n = AppLocalizations.of(context);

    return CustomScaffold(
      appBar: CustomAppBar(titleText: l10n.categoriesTitle),
      body: SafeArea(
        child: BlocBuilder<CategoryLoadBloc, CategoryLoadState>(
          builder: (context, state) {
            if (state is CategoryLoading || state is CategoryInitial) {
              return const Center(child: CircularProgressIndicator());
            } else if (state is CategoryError) {
              return Center(
                child: Text(
                  state.failure.toLocalizedString(context),
                  style: typography.body.medium,
                ),
              );
            } else if (state is CategoryLoaded) {
              return CategoryListContent(
                categories: state.categories,
                isSelectionMode: isSelectionMode,
                onAddCategory: () => showAddEditCategorySheet(context),
                onCategoryTap: (category) {
                  if (isSelectionMode) {
                    context.pop(category);
                  } else {
                    showAddEditCategorySheet(context, category);
                  }
                },
              );
            }
            return const SizedBox();
          },
        ),
      ),
    );
  }
}
