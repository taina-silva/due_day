import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/l10n_extension.dart';
import 'package:due_day/core/utils/app_constants.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/transactions/presentation/widgets/bottom_sheets/add_edit_transaction_bottom_sheet.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

enum _AddAction { importStatement, addManually }

/// Opens the sheet behind the central "+" (NAV-002): Import statement first,
/// then Add manually. The current tab stays selected.
Future<void> showAddActionSheet(BuildContext context) async {
  final action = await showModalBottomSheet<_AddAction>(
    context: context,
    useRootNavigator: true,
    backgroundColor: Colors.transparent,
    builder: (_) => const AddActionSheet(),
  );
  if (action == null || !context.mounted) return;

  switch (action) {
    case _AddAction.importStatement:
      await context.push('/transactions/import');
    case _AddAction.addManually:
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        useRootNavigator: true,
        enableDrag: false,
        builder: (_) => const AddEditTransactionBottomSheet(),
      );
  }
}

class AddActionSheet extends StatelessWidget {
  const AddActionSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final spacing = context.spacing;
    final radius = context.radius;

    return Container(
      padding: EdgeInsets.only(
        top: spacing.medium.height,
        bottom: AppConstants.bottomSafeArea(
          context,
          padding: spacing.medium.height,
        ),
      ),
      decoration: BoxDecoration(
        color: colors.lightBackground,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(radius.extraLarge),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40.width,
            height: 4.height,
            decoration: BoxDecoration(
              color: colors.resource.neutral.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(radius.circle),
            ),
          ),
          SizedBox(height: spacing.medium.height),
          _ActionTile(
            icon: Icons.upload_file_rounded,
            label: l10n.addActionImport,
            onTap: () => Navigator.of(context).pop(_AddAction.importStatement),
          ),
          _ActionTile(
            icon: Icons.edit_note_rounded,
            label: l10n.addActionManual,
            onTap: () => Navigator.of(context).pop(_AddAction.addManually),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;

    return ListTile(
      minTileHeight: AppConstants.minTouchTarget.scale,
      contentPadding: EdgeInsets.symmetric(
        horizontal: spacing.largeExtraLarge.width,
      ),
      leading: Icon(icon, color: colors.resource.primary),
      title: Text(
        label,
        style: typography.body.large.copyWith(fontWeight: FontWeight.w600),
      ),
      onTap: onTap,
    );
  }
}
