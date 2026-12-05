import 'dart:ui';

import 'package:due_day/core/design_system/theme/theme.dart';
import 'package:due_day/core/l10n/app_localizations.dart';
import 'package:due_day/core/utils/app_constants.dart';
import 'package:due_day/core/utils/extensions/num_extension.dart';
import 'package:flutter/material.dart';

class FloatingBottomNav extends StatelessWidget {
  /// Selected tab, 0…3 (Home, Transactions, Schedule, Settings). The central
  /// "+" is an action, never a tab (NAV-002).
  final int currentIndex;
  final ValueChanged<int> onTap;
  final VoidCallback onAddTap;

  const FloatingBottomNav({
    required this.currentIndex,
    required this.onTap,
    required this.onAddTap,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final spacing = context.spacing;
    final radius = context.radius;
    final l10n = AppLocalizations.of(context);

    return Container(
      margin: EdgeInsets.only(
        left: spacing.largeExtraLarge.width,
        right: spacing.largeExtraLarge.width,
        bottom: spacing.twoExtraLarge.height,
      ),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius.circle),
        boxShadow: [
          BoxShadow(
            color: const Color.fromRGBO(0, 0, 0, 0.04),
            blurRadius: 40.width,
            offset: Offset(0, 20.height),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius.circle),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 20.width, sigmaY: 20.height),
          child: Container(
            height: AppConstants.bottomNavHeight,
            padding: EdgeInsets.symmetric(
              horizontal: spacing.mediumLarge.width,
            ),
            color: Theme.of(context).colorScheme.surface.withValues(
              alpha: 0.8,
            ), // surface at 80% opacity
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _NavItem(
                  icon: Icons.home_outlined,
                  activeIcon: Icons.home_rounded,
                  label: l10n.navHome,
                  isSelected: currentIndex == 0,
                  onTap: () => onTap(0),
                ),
                _NavItem(
                  icon: Icons.receipt_long_outlined,
                  activeIcon: Icons.receipt_long_rounded,
                  label: l10n.navTrans,
                  isSelected: currentIndex == 1,
                  onTap: () => onTap(1),
                ),
                _AddButton(label: l10n.navAdd, onTap: onAddTap),
                _NavItem(
                  icon: Icons.event_outlined,
                  activeIcon: Icons.event_rounded,
                  label: l10n.navSchedule,
                  isSelected: currentIndex == 2,
                  onTap: () => onTap(2),
                ),
                _NavItem(
                  icon: Icons.settings_outlined,
                  activeIcon: Icons.settings_rounded,
                  label: l10n.navSettings,
                  isSelected: currentIndex == 3,
                  onTap: () => onTap(3),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _NavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final typography = context.typography;
    final spacing = context.spacing;
    final radius = context.radius;
    final size = context.sizes;

    final color = isSelected
        ? colors.resource.primary
        : colors.resource.secondary;

    final item = Semantics(
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minWidth: AppConstants.minTouchTarget.scale,
            minHeight: AppConstants.minTouchTarget.scale,
          ),
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: EdgeInsets.symmetric(
                horizontal: spacing.medium.width,
                vertical: spacing.smallMedium.height,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? colors.resource.primaryWith15Opacity
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(radius.circle),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isSelected ? activeIcon : icon,
                    color: color,
                    size: size.iconMedium,
                  ),
                  if (isSelected) ...[
                    SizedBox(width: spacing.smallMedium.width),
                    Flexible(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: typography.label.medium.copyWith(
                          color: color,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );

    // Only the selected tab carries a label, so only it may shrink; the
    // other tabs keep their icon-sized touch target.
    return isSelected ? Flexible(child: item) : item;
  }
}

/// The central "+" (NAV-002): opens the add sheet, never becomes selected.
class _AddButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _AddButton({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final size = context.sizes;

    return Semantics(
      button: true,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: AppConstants.minTouchTarget.scale,
          height: AppConstants.minTouchTarget.scale,
          decoration: BoxDecoration(
            color: colors.resource.primary,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.add_rounded,
            color: Theme.of(context).colorScheme.onPrimary,
            size: size.iconMedium,
          ),
        ),
      ),
    );
  }
}
