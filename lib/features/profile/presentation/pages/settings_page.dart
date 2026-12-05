import 'package:due_day/core/design_system/components/structure/custom_app_bar.dart';
import 'package:due_day/core/design_system/components/structure/custom_scaffold.dart';
import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/utils/app_constants.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:due_day/features/auth/domain/entities/user_entity.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:due_day/features/auth/presentation/bloc/auth_state.dart';
import 'package:due_day/features/profile/presentation/widgets/account/account_actions.dart';
import 'package:due_day/features/profile/presentation/widgets/bottom_sheets/change_photo_bottom_sheet.dart';
import 'package:due_day/features/profile/presentation/widgets/header/profile_avatar.dart';
import 'package:due_day/features/profile/presentation/widgets/header/profile_info.dart';
import 'package:due_day/features/profile/presentation/widgets/settings/language_selector.dart';
import 'package:due_day/features/profile/presentation/widgets/settings/notification_settings.dart';
import 'package:due_day/features/profile/presentation/widgets/settings/security_block.dart';
import 'package:due_day/features/profile/presentation/widgets/settings/theme_selector.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

/// The Settings tab (SET-003, NAV-003).
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final l10n = AppLocalizations.of(context);

    String userName = l10n.profileDefaultUserName;
    String userEmail = '';
    String initials = 'U';
    UserEntity? user;

    final authState = context.watch<AuthBloc>().state;

    if (authState is AuthAuthenticated) {
      user = authState.user;
      userName = user.name ?? l10n.profileDefaultUserName;
      userEmail = user.email;
      if (userName.isNotEmpty) {
        final parts = userName.split(' ');
        if (parts.length > 1) {
          initials = '${parts[0][0]}${parts[1][0]}'.toUpperCase();
        } else {
          initials = userName.substring(0, 1).toUpperCase();
        }
      }
    }

    return CustomScaffold(
      appBar: CustomAppBar(titleText: l10n.navSettings),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: spacing.largeExtraLarge.width,
          vertical: spacing.mediumLarge.height,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Profile Header
            Column(
              children: [
                ProfileAvatar(
                  initials: initials,
                  photoUrl: user?.photoUrl,
                  onTap: user == null
                      ? null
                      : () => showModalBottomSheet(
                          context: context,
                          isScrollControlled: true,
                          useRootNavigator: true,
                          builder: (_) =>
                              ChangePhotoBottomSheet(currentUser: user!),
                        ),
                ),
                ProfileInfo(userName: userName, userEmail: userEmail),
              ],
            ),

            SizedBox(height: spacing.extraLarge.height),

            // Accounts and Categories (NAV-003)
            _NavigationTiles(
              items: [
                _NavigationItem(
                  icon: Icons.account_balance_wallet_outlined,
                  label: l10n.accountsTitle,
                  onTap: () => context.push('/settings/accounts'),
                ),
                _NavigationItem(
                  icon: Icons.grid_view_rounded,
                  label: l10n.categoriesTitle,
                  onTap: () => context.push('/settings/categories'),
                ),
              ],
            ),
            SizedBox(height: spacing.mediumLarge.height),

            // Notifications (SET-002)
            const NotificationSettings(),
            SizedBox(height: spacing.mediumLarge.height),

            // Appearance
            const ThemeSelector(),
            SizedBox(height: spacing.mediumLarge.height),
            const LanguageSelector(),
            SizedBox(height: spacing.mediumLarge.height),

            // Security
            const SecurityBlock(),
            SizedBox(height: spacing.mediumLarge.height),

            // Data (SET-001) and sign out
            const DeleteDataAction(),
            SizedBox(height: spacing.mediumLarge.height),
            const SignOutAction(),

            SizedBox(
              height:
                  AppConstants.bottomNavHeight +
                  AppConstants.bottomSafeArea(
                    context,
                    padding: spacing.extraLarge.height,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NavigationItem {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _NavigationItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });
}

class _NavigationTiles extends StatelessWidget {
  final List<_NavigationItem> items;

  const _NavigationTiles({required this.items});

  @override
  Widget build(BuildContext context) {
    final typography = context.typography;
    final radius = context.radius;

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(radius.extraLarge),
      ),
      child: Column(
        children: [
          for (final item in items)
            ListTile(
              minTileHeight: AppConstants.minTouchTarget.scale,
              leading: Icon(item.icon, color: context.colors.resource.primary),
              title: Text(
                item.label,
                style: typography.body.large.copyWith(
                  fontWeight: FontWeight.bold,
                  color: context.onSurfaceColor,
                ),
              ),
              trailing: Icon(
                Icons.chevron_right,
                color: context.onSurfaceColor.withValues(alpha: 0.3),
              ),
              onTap: item.onTap,
            ),
        ],
      ),
    );
  }
}
