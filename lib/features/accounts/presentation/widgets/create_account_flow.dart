import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/features/accounts/domain/entities/account_category.dart';
import 'package:due_day/features/accounts/domain/entities/account_entity.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_action_bloc.dart';
import 'package:due_day/features/accounts/presentation/bloc/account_action_event.dart';
import 'package:due_day/features/accounts/presentation/widgets/add_edit_account_bottom_sheet.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

/// Opens the account form and returns the account once it is saved, or null
/// when the user cancels (IMP-018).
Future<AccountEntity?> showCreateAccountSheet(
  BuildContext context, {
  AccountCategory? initialCategory,
}) async {
  AccountEntity? pending;
  final accountBloc = context.read<AccountActionBloc>();
  final authState = context.read<AuthBloc>().state;
  final userId = authState is AuthAuthenticated ? authState.user.uid : '';

  final saved = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useRootNavigator: true,
    enableDrag: false,
    backgroundColor: Theme.of(context).colorScheme.surface,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(context.radius.extraLarge),
      ),
    ),
    builder: (_) => AddEditAccountBottomSheet(
      initialCategory: initialCategory,
      onSave: (name, category, dueDay) {
        pending = AccountEntity(
          id: const Uuid().v4(),
          userId: userId,
          name: name,
          category: category,
          dueDay: dueDay,
          createdAt: DateTime.now(),
        );
        accountBloc.add(AddAccountEvent(pending!));
      },
    ),
  );

  return saved == true ? pending : null;
}
