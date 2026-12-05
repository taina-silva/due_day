import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/settings/settings_bloc.dart';
import 'package:due_day/core/settings/settings_event.dart';
import 'package:due_day/core/settings/settings_state.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/profile/presentation/widgets/settings/settings_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class NotificationSettings extends StatelessWidget {
  const NotificationSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final spacing = context.spacing;
    final l10n = AppLocalizations.of(context);

    return SettingsSection(
      icon: Icons.notifications_active,
      iconColor: colors.system.warning,
      title: l10n.profileNotifications,
      children: [
        _SettingToggle(
          title: l10n.profilePushAlerts,
          description: l10n.profilePushAlertsDesc,
          value: (state) => state.pushNotificationsEnabled,
          onChanged: (val) => TogglePushNotificationsEvent(val),
        ),
        SizedBox(height: spacing.medium.height),
        _SettingToggle(
          key: const Key('import_reminder_toggle'),
          title: l10n.profileImportReminder,
          description: l10n.profileImportReminderDesc,
          value: (state) => state.importReminderEnabled,
          onChanged: (val) => ToggleImportReminderEvent(val),
        ),
      ],
    );
  }
}

/// A labelled switch bound to a [SettingsState] flag.
class _SettingToggle extends StatelessWidget {
  final String title;
  final String description;
  final bool Function(SettingsState state) value;
  final SettingsEvent Function(bool value) onChanged;

  const _SettingToggle({
    required this.title,
    required this.description,
    required this.value,
    required this.onChanged,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;

    return BlocBuilder<SettingsBloc, SettingsState>(
      builder: (context, state) {
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: typography.body.large.copyWith(
                      fontWeight: FontWeight.bold,
                      color: context.onSurfaceColor,
                    ),
                  ),
                  Text(
                    description,
                    style: typography.label.small.copyWith(
                      color: colors.resource.secondary,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: value(state),
              activeThumbColor: colors.resource.primary,
              onChanged: (val) =>
                  context.read<SettingsBloc>().add(onChanged(val)),
            ),
          ],
        );
      },
    );
  }
}
