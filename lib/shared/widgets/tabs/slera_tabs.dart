import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_shadows.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../ds/slera_liquid_glass.dart';
import '../layout/slera_breakpoints.dart';

/// Item configuration for a [SleraTabBar].
class SleraTabItem<T extends Object> {
  const SleraTabItem({
    required this.value,
    required this.label,
    this.icon,
    this.svgAsset,
    this.iconPair,
    this.badge,
  });

  final T value;
  final String label;
  final IconData? icon;
  final String? svgAsset;
  final AppIconPair? iconPair;
  final String? badge;
}

/// The unified canonical Tab Bar for Slera.
/// Uses a tactile, iOS 26 / Material 3 sliding capsule pill design.
/// Built strictly with design tokens and supports both direct state callbacks
/// and [TabController] synchronization with [TabBarView].
///
/// Features:
/// - Stretches all tabs to fill the available width (with regular horizontal padding).
/// - Automatically collapses inactive tabs to icons when tabs exceed screen width
///   or when [collapseInactive] is true, eliminating horizontal scrolling.
/// - Sliding animated pill thumb behind the active tab.
class SleraTabBar<T extends Object> extends StatelessWidget
    implements PreferredSizeWidget {
  const SleraTabBar({
    super.key,
    required this.items,
    required this.selectedValue,
    required this.onChanged,
    this.padding,
    this.isScrollable = false,
    this.collapseInactive,
    this.desktopAlignment = Alignment.center,
    this.showDesktopDivider = true,
  }) : tabController = null;

  /// Alternative constructor to control a [TabController] (e.g. for [TabBarView]).
  const SleraTabBar.controller({
    super.key,
    required this.items,
    required TabController this.tabController,
    this.padding,
    this.isScrollable = false,
    this.collapseInactive,
    this.desktopAlignment = Alignment.center,
    this.showDesktopDivider = true,
  }) : selectedValue = null,
       onChanged = null;

  final List<SleraTabItem<T>> items;
  final T? selectedValue;
  final ValueChanged<T>? onChanged;
  final TabController? tabController;
  final EdgeInsetsGeometry? padding;
  final bool isScrollable;

  /// When true, inactive tabs only show their icon, and only the active tab
  /// shows its label. When null, auto-detected based on available width and tab count.
  final bool? collapseInactive;

  /// Alignment of the intrinsic-width desktop web tab strip (`>= 840px`).
  final AlignmentGeometry desktopAlignment;

  /// Whether to render the subtle bottom hairline divider on desktop (`>= 840px`).
  final bool showDesktopDivider;

  static const double height = 44.0;

  @override
  Size get preferredSize => const Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final effectiveController =
        tabController ?? DefaultTabController.maybeOf(context);
    if (effectiveController != null) {
      final anim = effectiveController.animation ?? effectiveController;
      return AnimatedBuilder(
        animation: anim,
        builder: (context, _) => _buildControl(context, effectiveController),
      );
    }
    return _buildControl(context, null);
  }

  Widget _buildControl(BuildContext context, TabController? controller) {
    if (items.isEmpty) return const SizedBox.shrink();

    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final activeThumbColor = ext.surfaceElevatedColor.withValues(
      alpha: isDark ? 0.88 : 0.92,
    );
    final activeThumbBorder = isDark ? ext.glassBorder : ext.borderHairline;

    final double animValue;
    final int activeIndex;
    if (controller != null) {
      final rawAnim =
          controller.animation?.value ?? controller.index.toDouble();
      animValue = rawAnim.clamp(0.0, (items.length - 1).toDouble());
      activeIndex = animValue.round().clamp(0, items.length - 1);
    } else if (selectedValue != null) {
      final idx = items.indexWhere((it) => it.value == selectedValue);
      activeIndex = idx >= 0 ? idx : 0;
      animValue = activeIndex.toDouble();
    } else {
      activeIndex = 0;
      animValue = 0.0;
    }

    final isDesktop = SleraBreakpoints.isDesktop(MediaQuery.sizeOf(context).width);
    if (isDesktop) {
      Widget desktopControl = _buildDesktopControl(
        context,
        controller: controller,
        animValue: animValue,
        activeIndex: activeIndex,
        activeThumbColor: activeThumbColor,
        activeThumbBorder: activeThumbBorder,
        isDark: isDark,
        ext: ext,
      );
      if (padding != null) {
        desktopControl = Padding(padding: padding!, child: desktopControl);
      }
      return desktopControl;
    }

    Widget control = LayoutBuilder(
      builder: (context, constraints) {
        final totalWidth = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;

        const double innerPadding = 2.5;
        const double borderWidth = 0.8;
        final availableWidth = math.max(
          0.0,
          totalWidth - (innerPadding * 2) - (borderWidth * 2),
        );

        // Determine if inactive tabs should collapse to icons (only when every item has an icon)
        final allItemsHaveIcons = items.every(
          (item) =>
              item.icon != null ||
              item.svgAsset != null ||
              item.iconPair != null,
        );
        final shouldCollapse =
            allItemsHaveIcons &&
            (collapseInactive ??
                (items.length >= 5 ||
                    (items.length >= 4 && availableWidth < 400.0) ||
                    (items.length > 2 && availableWidth < 340.0)));

        final double compactWidth;
        final double activeWidth;
        if (shouldCollapse) {
          compactWidth = 44.0;
          final inactiveCount = items.length - 1;
          activeWidth = math.max(
            compactWidth,
            availableWidth - (compactWidth * inactiveCount),
          );
        } else {
          compactWidth = availableWidth / items.length;
          activeWidth = compactWidth;
        }

        final int floorIndex = animValue.floor().clamp(0, items.length - 1);
        final int ceilIndex = animValue.ceil().clamp(0, items.length - 1);
        final double fraction = animValue - floorIndex;

        double getItemWidth(int index) {
          if (!shouldCollapse) return compactWidth;
          if (floorIndex == ceilIndex) {
            return index == floorIndex ? activeWidth : compactWidth;
          }
          if (index == floorIndex) {
            return compactWidth +
                (activeWidth - compactWidth) * (1.0 - fraction);
          }
          if (index == ceilIndex) {
            return compactWidth + (activeWidth - compactWidth) * fraction;
          }
          return compactWidth;
        }

        final double thumbLeft;
        final double thumbWidth;
        if (!shouldCollapse) {
          thumbLeft = animValue * compactWidth;
          thumbWidth = compactWidth;
        } else {
          thumbLeft = animValue * compactWidth;
          thumbWidth = activeWidth;
        }

        final thumbWidget = Container(
          decoration: BoxDecoration(
            color: activeThumbColor,
            borderRadius: AppRadius.pillRadius,
            border: Border.all(color: activeThumbBorder, width: 0.7),
            boxShadow: isDark
                ? AppShadows.tabThumbDark
                : AppShadows.tabThumbLight,
          ),
        );

        return SleraLiquidGlass(
          isPill: true,
          blur: 22.0,
          width: double.infinity,
          constraints: const BoxConstraints(minHeight: height),
          borderWidth: borderWidth,
          padding: const EdgeInsets.all(innerPadding),
          shadows: isDark
              ? AppShadows.floatingNavDark
              : AppShadows.floatingNav,
          child: SizedBox(
            height: height - (innerPadding * 2) - (borderWidth * 2),
            child: Stack(
              clipBehavior: Clip.none,
              children: [
              if (controller != null)
                Positioned(
                  left: thumbLeft,
                  top: 0,
                  bottom: 0,
                  width: thumbWidth,
                  child: thumbWidget,
                )
              else
                AnimatedPositioned(
                  duration: AppAnimations.medium,
                  curve: AppAnimations.emphasized,
                  left: thumbLeft,
                  top: 0,
                  bottom: 0,
                  width: thumbWidth,
                  child: thumbWidget,
                ),

              Row(
                children: List.generate(items.length, (i) {
                  final double tabActivation = controller != null
                      ? (1.0 - (animValue - i).abs()).clamp(0.0, 1.0)
                      : (i == activeIndex ? 1.0 : 0.0);
                  final hasIcon =
                      items[i].icon != null ||
                      items[i].svgAsset != null ||
                      items[i].iconPair != null;
                  final canCollapse = shouldCollapse && hasIcon;

                  if (!shouldCollapse) {
                    return Expanded(
                      child: SizedBox(
                        height: double.infinity,
                        child: _buildTabItem(
                          context,
                          item: items[i],
                          index: i,
                          activation: tabActivation,
                          canCollapse: canCollapse,
                          ext: ext,
                          controller: controller,
                        ),
                      ),
                    );
                  }
                  if (controller != null) {
                    return SizedBox(
                      width: getItemWidth(i),
                      height: double.infinity,
                      child: _buildTabItem(
                        context,
                        item: items[i],
                        index: i,
                        activation: tabActivation,
                        canCollapse: canCollapse,
                        ext: ext,
                        controller: controller,
                      ),
                    );
                  }
                  return AnimatedContainer(
                    duration: AppAnimations.medium,
                    curve: AppAnimations.emphasized,
                    width: getItemWidth(i),
                    height: double.infinity,
                    child: _buildTabItem(
                      context,
                      item: items[i],
                      index: i,
                      activation: tabActivation,
                      canCollapse: canCollapse,
                      ext: ext,
                      controller: controller,
                    ),
                  );
                }),
              ),
              ],
            ),
          ),
        );
      },
    );

    if (padding != null) {
      control = Padding(padding: padding!, child: control);
    }

    return control;
  }

  Widget _buildTabItem(
    BuildContext context, {
    required SleraTabItem<T> item,
    required int index,
    required double activation,
    required bool canCollapse,
    required AppThemeExtension ext,
    required TabController? controller,
  }) {
    final isSelected = activation >= 0.5;

    Widget buildItemContent(double animT) {
      final curvedT = AppAnimations.emphasized.transform(animT.clamp(0.0, 1.0));
      final effectiveColor =
          Color.lerp(ext.textSecondary, ext.textPrimary, curvedT) ??
          ext.textPrimary;

      final effectiveStyle = AppTypography.subheadlineEmphasized.copyWith(
        color: effectiveColor,
      );

      return Container(
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!canCollapse) ...[
              Expanded(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.center,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (item.iconPair != null) ...[
                        AppIcon(
                          item.iconPair!,
                          size: AppIconSize.inline,
                          color: effectiveColor,
                        ),
                      ] else if (item.svgAsset != null) ...[
                        AppIcon.svg(
                          item.svgAsset!,
                          size: AppIconSize.inline,
                          color: effectiveColor,
                        ),
                      ] else if (item.icon != null) ...[
                        Icon(
                          item.icon,
                          size: AppIconSize.inline,
                          color: effectiveColor,
                        ),
                      ],
                      if (item.icon != null ||
                          item.svgAsset != null ||
                          item.iconPair != null)
                        const SizedBox(width: AppSpacing.xs),
                      Text(
                        item.label,
                        maxLines: 1,
                        softWrap: false,
                        style: effectiveStyle,
                      ),
                      if (item.badge != null) ...[
                        const SizedBox(width: AppSpacing.xs),
                        _buildBadge(item.badge!, curvedT, ext),
                      ],
                    ],
                  ),
                ),
              ),
            ] else ...[
              if (item.iconPair != null) ...[
                AppIcon(
                  item.iconPair!,
                  size: AppIconSize.inline,
                  color: effectiveColor,
                ),
              ] else if (item.svgAsset != null) ...[
                AppIcon.svg(
                  item.svgAsset!,
                  size: AppIconSize.inline,
                  color: effectiveColor,
                ),
              ] else if (item.icon != null) ...[
                Icon(item.icon, size: AppIconSize.inline, color: effectiveColor),
              ],
              if (animT > 0.01) ...[
                Flexible(
                  child: Opacity(
                    opacity: animT.clamp(0.0, 1.0),
                    child: ClipRect(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        widthFactor: animT.clamp(0.0, 1.0),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (item.icon != null ||
                                item.svgAsset != null ||
                                item.iconPair != null)
                              const SizedBox(width: AppSpacing.xs),
                            Flexible(
                              child: Text(
                                item.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: effectiveStyle,
                              ),
                            ),
                            if (item.badge != null) ...[
                              const SizedBox(width: AppSpacing.xs),
                              _buildBadge(item.badge!, curvedT, ext),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ],
        ),
      );
    }

    Widget content;
    if (controller != null) {
      content = buildItemContent(activation);
    } else {
      content = TweenAnimationBuilder<double>(
        tween: Tween<double>(end: activation),
        duration: AppAnimations.medium,
        curve: AppAnimations.emphasized,
        builder: (context, val, _) => buildItemContent(val),
      );
    }

    return Semantics(
      button: true,
      selected: isSelected,
      label: item.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            HapticFeedback.selectionClick();
            if (controller != null) {
              controller.animateTo(index);
            } else {
              onChanged?.call(item.value);
            }
          },
          child: content,
        ),
      ),
    );
  }

  Widget _buildDesktopControl(
    BuildContext context, {
    required TabController? controller,
    required double animValue,
    required int activeIndex,
    required Color activeThumbColor,
    required Color activeThumbBorder,
    required bool isDark,
    required AppThemeExtension ext,
  }) {
    const double innerPadding = 3.0;
    const double borderWidth = 0.9;
    final alignmentX = items.length <= 1
        ? 0.0
        : -1.0 + (2.0 * animValue / (items.length - 1));
    final thumbWidget = DecoratedBox(
      decoration: BoxDecoration(
        color: activeThumbColor,
        borderRadius: AppRadius.pillRadius,
        border: Border.all(color: activeThumbBorder, width: 0.7),
        boxShadow: isDark ? AppShadows.tabThumbDark : AppShadows.tabThumbLight,
      ),
    );

    return SleraLiquidGlass(
      isPill: true,
      blur: 22.0,
      width: double.infinity,
      borderWidth: borderWidth,
      constraints: const BoxConstraints(minHeight: height),
      padding: const EdgeInsets.all(innerPadding),
      shadows: isDark
          ? AppShadows.floatingNavDark
          : AppShadows.floatingNav,
      child: SizedBox(
        height: height - (innerPadding * 2) - (borderWidth * 2),
        child: Stack(
          children: [
            Positioned.fill(
              child: controller != null
                  ? Align(
                      alignment: Alignment(alignmentX, 0),
                      child: FractionallySizedBox(
                        widthFactor: 1 / items.length,
                        heightFactor: 1,
                        child: thumbWidget,
                      ),
                    )
                  : AnimatedAlign(
                      duration: AppAnimations.medium,
                      curve: AppAnimations.springCurve,
                      alignment: Alignment(alignmentX, 0),
                      child: FractionallySizedBox(
                        widthFactor: 1 / items.length,
                        heightFactor: 1,
                        child: thumbWidget,
                      ),
                    ),
            ),
            Row(
              children: List.generate(items.length, (i) {
                final double tabActivation = controller != null
                    ? (1.0 - (animValue - i).abs()).clamp(0.0, 1.0)
                    : (i == activeIndex ? 1.0 : 0.0);
                final item = items[i];

                void handleTap() {
                  HapticFeedback.selectionClick();
                  if (controller != null) {
                    controller.animateTo(i);
                  } else {
                    onChanged?.call(item.value);
                  }
                }

                final tabWidget = controller != null
                    ? _DesktopTabButton(
                        item: item,
                        activation: tabActivation,
                        isSelected: i == activeIndex,
                        ext: ext,
                        onTap: handleTap,
                      )
                    : TweenAnimationBuilder<double>(
                        tween: Tween<double>(end: tabActivation),
                        duration: AppAnimations.medium,
                        curve: AppAnimations.emphasized,
                        builder: (context, val, _) => _DesktopTabButton(
                          item: item,
                          activation: val,
                          isSelected: i == activeIndex,
                          ext: ext,
                          onTap: handleTap,
                        ),
                      );

                return Expanded(child: tabWidget);
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBadge(String badge, double t, AppThemeExtension ext) {
    final badgeBg = Color.lerp(ext.borderHairline, AppColors.primary, t)!;
    final badgeTextColor = Color.lerp(
      ext.textSecondary,
      AppColors.textOnPrimary,
      t,
    )!;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.xs,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: badgeBg,
        borderRadius: AppRadius.pillRadius,
      ),
      child: Text(
        badge,
        style: AppTypography.caption2Emphasized.copyWith(color: badgeTextColor),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// BACKWARD-COMPATIBLE ALIASES
// ─────────────────────────────────────────────────────────────────────────────

/// Alias for [SleraTabBar] to preserve existing call-sites while migrating.
typedef SleraSubTabBar<T extends Object> = SleraTabBar<T>;

/// Alias for [SleraTabItem] to preserve existing call-sites while migrating.
typedef SleraSubTabItem<T extends Object> = SleraTabItem<T>;

class _DesktopTabButton<T extends Object> extends StatefulWidget {
  const _DesktopTabButton({
    required this.item,
    required this.activation,
    required this.isSelected,
    required this.ext,
    required this.onTap,
  });

  final SleraTabItem<T> item;
  final double activation;
  final bool isSelected;
  final AppThemeExtension ext;
  final VoidCallback onTap;

  @override
  State<_DesktopTabButton<T>> createState() => _DesktopTabButtonState<T>();
}

class _DesktopTabButtonState<T extends Object>
    extends State<_DesktopTabButton<T>> {
  var _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final ext = widget.ext;
    final item = widget.item;
    final curvedT = AppAnimations.emphasized.transform(
      widget.activation.clamp(0.0, 1.0),
    );
    final effectiveColor =
        Color.lerp(ext.textSecondary, ext.textPrimary, curvedT) ??
        ext.textPrimary;
    final effectiveStyle = AppTypography.subheadlineEmphasized.copyWith(
      color: effectiveColor,
    );

    final badgeBg = Color.lerp(ext.borderHairline, AppColors.primary, curvedT)!;
    final badgeTextColor = Color.lerp(
      ext.textSecondary,
      AppColors.textOnPrimary,
      curvedT,
    )!;

    return Semantics(
      button: true,
      selected: widget.isSelected,
      label: item.label,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: SleraTabBar.height - 7.8,
            ),
            child: AnimatedContainer(
              duration: AppAnimations.fast,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.base,
                vertical: AppSpacing.xs6,
              ),
              decoration: BoxDecoration(
                color: _isHovered && !widget.isSelected
                    ? ext.surfaceAltColor.withValues(alpha: 0.45)
                    : AppColors.transparent,
                borderRadius: AppRadius.pillRadius,
              ),
              alignment: Alignment.center,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (item.iconPair != null)
                    AppIcon(
                      item.iconPair!,
                      selected: widget.isSelected,
                      size: AppIconSize.inline,
                      color: effectiveColor,
                    )
                  else if (item.svgAsset != null)
                    AppIcon.svg(
                      item.svgAsset!,
                      size: AppIconSize.inline,
                      color: effectiveColor,
                    )
                  else if (item.icon != null)
                    Icon(
                      item.icon,
                      size: AppIconSize.inline,
                      color: effectiveColor,
                    ),
                  if (item.icon != null ||
                      item.svgAsset != null ||
                      item.iconPair != null)
                    const SizedBox(width: AppSpacing.xs),
                  Text(
                    item.label,
                    maxLines: 1,
                    softWrap: false,
                    style: effectiveStyle,
                  ),
                  if (item.badge != null) ...[
                    const SizedBox(width: AppSpacing.xs),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs,
                        vertical: AppSpacing.xxs,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: AppRadius.pillRadius,
                      ),
                      child: Text(
                        item.badge!,
                        style: AppTypography.caption2Emphasized.copyWith(
                          color: badgeTextColor,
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
  }
}
