import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/features/categories/domain/entities/category_entity.dart';
import 'package:due_day/features/categories/presentation/bloc/category_action_bloc.dart';
import 'package:due_day/features/categories/presentation/bloc/category_action_event.dart';
import 'package:due_day/features/categories/presentation/widgets/bottom_sheets/add_edit_category_bottom_sheet.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

/// Opens the add/edit category sheet (CAT-001, CAT-003).
void showAddEditCategorySheet(
  BuildContext context, [
  CategoryEntity? category,
]) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    enableDrag: false,
    backgroundColor: context.surfaceColor,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.radius.extraLarge),
      ),
    ),
    builder: (ctx) {
      return AddEditCategoryBottomSheet(
        category: category,
        onSave: (name, icon, color) {
          final userId = FirebaseAuth.instance.currentUser?.uid ?? '';
          final categoryBloc = context.read<CategoryActionBloc>();

          if (category == null) {
            categoryBloc.add(
              AddCategoryEvent(
                CategoryEntity(
                  id: const Uuid().v4(),
                  userId: userId,
                  name: name,
                  color: color,
                  icon: icon,
                  createdAt: DateTime.now(),
                ),
              ),
            );
          } else {
            categoryBloc.add(
              UpdateCategoryEvent(
                CategoryEntity(
                  id: category.id,
                  userId: category.userId,
                  name: name,
                  color: color,
                  icon: icon,
                  createdAt: category.createdAt,
                  transactionCount: category.transactionCount,
                  kind: category.kind,
                ),
              ),
            );
          }
        },
      );
    },
  );
}
