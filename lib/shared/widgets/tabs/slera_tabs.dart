import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';

// ── 1. MAIN TAB BAR (Underline Indicator) ──────────────────────────────────

/// Standard primary tab bar with an active underline indicator and subtle divider.
/// Matches the main tab design seen on Profile (Posts | Saved), Kitchen, and Search.
class SleraMainTabBar extends StatelessWidget implements PreferredSizeWidget {
  const SleraMainTabBar({
    super.key,
    required this.tabs,
    this.controller,
    this.isScrollable = false,
    this.padding,
    this.onTap,
  });

  final List<Widget> tabs;
  final TabController? controller;
  final bool isScrollable;
  final EdgeInsetsGeometry? padding;
  final ValueChanged<int>? onTap;

  static const double height = 48.0;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      height: height,
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        border: Border(
          bottom: BorderSide(
            color: theme.colorScheme.outlineVariant.withValues(
              alpha: isDark ? 0.15 : 0.45,
            ),
            width: 0.8,
          ),
        ),
      ),
      padding: padding ??
          const EdgeInsets.symmetric(horizontal: AppSpacing.screenPadding),
      child: TabBar(
        controller: controller,
        isScrollable: isScrollable,
        dividerColor: Colors.transparent,
        indicatorColor: AppColors.primary,
        indicatorWeight: 3.0,
        indicatorSize: TabBarIndicatorSize.tab,
        labelColor: theme.colorScheme.primary,
        unselectedLabelColor: theme.colorScheme.onSurfaceVariant,
        labelStyle: AppTypography.headline.copyWith(
          letterSpacing: -0.02,
          fontWeight: FontWeight.w700,
        ),
        unselectedLabelStyle: AppTypography.subheadline.copyWith(
          letterSpacing: -0.02,
          fontWeight: FontWeight.w500,
        ),
        onTap: onTap,
        tabs: tabs,
      ),
    );
  }
}

// ── 2. SUB TAB BAR (Sliding Capsule Pill) ──────────────────────────────────

/// Item configuration for a [SleraSubTabBar].
class SleraSubTabItem<T extends Object> {
  const SleraSubTabItem({
    required this.value,
    required this.label,
    this.icon,
    this.badge,
  });

  final T value;
  final String label;
  final IconData? icon;
  final String? badge;
}

/// Standard secondary sub-tab bar using an iOS 26 / Material 3 sliding pill design.
/// Matches the sub-tab design seen in Profile (Recipes | Bites), Home Dashboard,
/// and Chat Info. Fully styled for both light and dark mode.
class SleraSubTabBar<T extends Object> extends StatelessWidget {
  const SleraSubTabBar({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onChanged,
    this.padding,
  }) : tabController = null;

  /// Alternative constructor to control a [TabController] (e.g. for [TabBarView]).
  SleraSubTabBar.controller({
    super.key,
    required this.items,
    required TabController this.tabController,
    this.padding,
  })  : selectedValue = items[tabController.index].value,
        onChanged = null;

  final List<SleraSubTabItem<T>> items;
  final T selectedValue;
  final ValueChanged<T>? onChanged;
  final TabController? tabController;
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final containerBg = isDark ? AppColors.surfaceAltDark : AppColors.surfaceAlt;
    final activeThumbColor = isDark ? const Color(0xFF38383A) : Colors.white;

    final resolvedSelectedValue = tabController != null
        ? items[tabController!.index.clamp(0, items.length - 1)].value
        : selectedValue;

    final children = <T, Widget>{};
    for (final item in items) {
      final isSelected = item.value == resolvedSelectedValue;
      children[item.value] = Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (item.icon != null) ...[
              Icon(
                item.icon,
                size: 15,
                color: isSelected
                    ? (isDark ? Colors.white : AppColors.textPrimary)
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: 6),
            ],
            Text(
              item.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: (isSelected
                      ? AppTypography.subheadlineEmphasized
                      : AppTypography.subheadline)
                  .copyWith(
                color: isSelected
                    ? (isDark ? Colors.white : AppColors.textPrimary)
                    : theme.colorScheme.onSurfaceVariant,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
            if (item.badge != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary
                      : theme.colorScheme.outlineVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  item.badge!,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: isSelected
                        ? Colors.white
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    Widget control = Container(
      decoration: BoxDecoration(
        color: containerBg,
        borderRadius: AppRadius.buttonRadius,
        border: Border.all(
          color: theme.colorScheme.outlineVariant.withValues(
            alpha: isDark ? 0.15 : 0.35,
          ),
          width: 0.8,
        ),
      ),
      padding: const EdgeInsets.all(2),
      child: CupertinoSlidingSegmentedControl<T>(
        groupValue: resolvedSelectedValue,
        backgroundColor: Colors.transparent,
        thumbColor: activeThumbColor,
        padding: EdgeInsets.zero,
        children: children,
        onValueChanged: (val) {
          if (val != null) {
            if (tabController != null) {
              final idx = items.indexWhere((it) => it.value == val);
              if (idx >= 0) {
                tabController!.animateTo(idx);
              }
            } else {
              onChanged?.call(val);
            }
          }
        },
      ),
    );

    if (padding != null) {
      control = Padding(padding: padding!, child: control);
    }

    return control;
  }
}
