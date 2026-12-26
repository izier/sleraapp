import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../navigation/slera_back_button.dart';
import 'slera_liquid_glass.dart';

/// Unified large-title desktop & standalone page header.
class SleraPageHeader extends StatelessWidget {
  const SleraPageHeader({
    super.key,
    required this.title,
    this.leading,
    this.eyebrow,
    this.subtitle,
    this.actions,
  });

  final String title;
  final Widget? leading;
  final String? eyebrow;
  final String? subtitle;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        if (leading != null) ...[
          leading!,
          const SizedBox(width: AppSpacing.base),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (eyebrow != null && eyebrow!.isNotEmpty) ...[
                Text(
                  eyebrow!.toUpperCase(),
                  style: AppTypography.caption2Emphasized.copyWith(
                    color: ext.primaryText,
                    letterSpacing: 0.66,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
              ],
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.title1Emphasized.copyWith(
                  fontSize: 28,
                  letterSpacing: -0.9,
                  height: 1.15,
                  color: ext.textPrimary,
                ),
              ),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.subheadline.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actions != null && actions!.isNotEmpty) ...[
          const SizedBox(width: AppSpacing.base),
          Wrap(
            spacing: AppSpacing.sm,
            runSpacing: AppSpacing.sm,
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: actions!,
          ),
        ],
      ],
    );
  }
}

List<Widget>? _spaceAppBarActions(List<Widget>? actions, double actionGap) {
  if (actions == null || actions.isEmpty) return null;
  final spaced = <Widget>[];
  for (var i = 0; i < actions.length; i++) {
    if (i > 0) spaced.add(SizedBox(width: actionGap));
    spaced.add(actions[i]);
  }
  return spaced;
}

/// Shared floating frosted pill bar used by [SleraDesktopAppBar],
/// [SleraSliverAppBar], and [SleraFloatingAppBarShell].
class SleraFloatingPillBar extends StatelessWidget {
  const SleraFloatingPillBar({
    super.key,
    this.title,
    this.titleWidget,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.actions,
    this.sidePadding = AppSpacing.screenPadding,
    this.actionGap = AppSpacing.sm,
    this.maxWidth,
    this.glassColor,
    this.borderColor,
    this.foregroundColor,
    this.bottomPadding = 6.0,
  }) : assert(title != null || titleWidget != null);

  final String? title;
  final Widget? titleWidget;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final List<Widget>? actions;
  final double sidePadding;
  final double actionGap;
  final double? maxWidth;
  final Color? glassColor;
  final Color? borderColor;
  final Color? foregroundColor;
  final double bottomPadding;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final effectiveLeading = leading ??
        ((automaticallyImplyLeading &&
                (ModalRoute.of(context)?.impliesAppBarDismissal ?? false))
            ? const SleraBackButton()
            : null);
    final hasLeading = effectiveLeading != null;
    final spacedActions = _spaceAppBarActions(actions, actionGap);
    final effectiveFg = foregroundColor ?? ext.textPrimary;

    return Padding(
      padding: EdgeInsets.fromLTRB(sidePadding, 8.0, sidePadding, bottomPadding),
      child: Align(
        alignment: Alignment.center,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth ?? double.infinity),
          child: SleraLiquidGlass(
            isPill: true,
            height: 58.0,
            color: glassColor,
            borderColor: borderColor,
            padding: EdgeInsets.fromLTRB(
              hasLeading ? 8.0 : 16.0,
              0.0,
              8.0,
              0.0,
            ),
            child: Row(
              children: [
                if (hasLeading) ...[
                  effectiveLeading,
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: DefaultTextStyle.merge(
                    style: AppTypography.title3Emphasized.copyWith(
                      color: effectiveFg,
                      letterSpacing: -0.4,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: titleWidget ??
                        Text(
                          title!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  ),
                ),
                if (spacedActions != null && spacedActions.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    flex: 0,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: spacedActions,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Hosts a floating frosted pill [appBar] over a tabbed [NestedScrollView]
/// running with `floatHeaderSlivers: false` so inner tab lists always scroll
/// back to top before outer header metadata reveals, while ONLY the pill bar
/// hides on downward scroll and slides back on upward scroll.
class SleraFloatingAppBarShell extends StatefulWidget {
  const SleraFloatingAppBarShell({
    super.key,
    required this.appBar,
    required this.builder,
    this.toolbarHeight = 72.0,
  });

  final Widget appBar;
  final Widget Function(BuildContext context, Widget topClearanceSliver)
  builder;
  final double toolbarHeight;

  @override
  State<SleraFloatingAppBarShell> createState() =>
      _SleraFloatingAppBarShellState();
}

class _SleraFloatingAppBarShellState extends State<SleraFloatingAppBarShell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final CurvedAnimation _reveal;
  double _accumulatedDelta = 0.0;
  bool _isVisible = true;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      value: 1.0,
      duration: AppAnimations.base,
      reverseDuration: AppAnimations.fast,
    );
    _reveal = CurvedAnimation(
      parent: _controller,
      curve: AppAnimations.springCurve,
      reverseCurve: AppAnimations.exit,
    );
  }

  @override
  void dispose() {
    _reveal.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _setVisible(bool visible, BuildContext context) {
    if (visible == _isVisible) return;
    _isVisible = visible;
    if (AppAnimations.isReducedMotion(context)) {
      _controller.value = visible ? 1.0 : 0.0;
    } else if (visible) {
      _controller.forward();
    } else {
      _controller.reverse();
    }
  }

  bool _onScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;
    if (notification is! ScrollUpdateNotification) return false;

    final delta = notification.scrollDelta ?? 0.0;
    if (notification.depth == 0 && notification.metrics.pixels <= 12.0) {
      _accumulatedDelta = 0.0;
      _setVisible(true, context);
      return false;
    }

    if (notification.metrics.pixels < 0.0 ||
        notification.metrics.pixels > notification.metrics.maxScrollExtent) {
      return false;
    }
    if (delta == 0.0) return false;

    if ((_accumulatedDelta > 0 && delta < 0) ||
        (_accumulatedDelta < 0 && delta > 0)) {
      _accumulatedDelta = 0.0;
    }
    _accumulatedDelta += delta;

    if (_accumulatedDelta > 16.0 &&
        (notification.depth > 0 || notification.metrics.pixels > 24.0)) {
      _accumulatedDelta = 0.0;
      _setVisible(false, context);
    } else if (_accumulatedDelta < -12.0) {
      _accumulatedDelta = 0.0;
      _setVisible(true, context);
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final topClearanceSliver = ListenableBuilder(
      listenable: _reveal,
      builder: (ctx, _) {
        final topInset = MediaQuery.paddingOf(ctx).top;
        return _SleraTopClearanceSliver(
          scrollExtent: topInset + widget.toolbarHeight,
          visibleExtent: topInset + widget.toolbarHeight * _reveal.value,
        );
      },
    );

    return Stack(
      children: [
        NotificationListener<ScrollNotification>(
          onNotification: _onScrollNotification,
          child: widget.builder(context, topClearanceSliver),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: AnimatedBuilder(
            animation: _reveal,
            builder: (ctx, child) {
              final topInset = MediaQuery.paddingOf(ctx).top;
              final dy = -(topInset + widget.toolbarHeight) * (1.0 - _reveal.value);
              return IgnorePointer(
                ignoring: _reveal.value < 0.05,
                child: Transform.translate(
                  offset: Offset(0, dy),
                  child: Padding(
                    padding: EdgeInsets.only(top: topInset),
                    child: child,
                  ),
                ),
              );
            },
            child: widget.appBar,
          ),
        ),
      ],
    );
  }
}

/// Reserves a constant [scrollExtent] in the outer scroll sequence while
/// animating its pinned [visibleExtent] (`layoutExtent` & `paintExtent`).
///
/// Keeping [scrollExtent] fixed prevents scrolled-off header metadata beneath
/// it from peeking back down when the floating pill bar reveals during an
/// upward scroll inside a [NestedScrollView] tab.
class _SleraTopClearanceSliver extends LeafRenderObjectWidget {
  const _SleraTopClearanceSliver({
    required this.scrollExtent,
    required this.visibleExtent,
  });

  final double scrollExtent;
  final double visibleExtent;

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderSleraTopClearanceSliver(
      scrollExtent: scrollExtent,
      visibleExtent: visibleExtent,
    );
  }

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderSleraTopClearanceSliver renderObject,
  ) {
    renderObject
      ..scrollExtent = scrollExtent
      ..visibleExtent = visibleExtent;
  }
}

class _RenderSleraTopClearanceSliver extends RenderSliver {
  _RenderSleraTopClearanceSliver({
    required double scrollExtent,
    required double visibleExtent,
  }) : _scrollExtent = scrollExtent,
       _visibleExtent = visibleExtent;

  double _scrollExtent;
  double get scrollExtent => _scrollExtent;
  set scrollExtent(double value) {
    if (_scrollExtent == value) return;
    _scrollExtent = value;
    markNeedsLayout();
  }

  double _visibleExtent;
  double get visibleExtent => _visibleExtent;
  set visibleExtent(double value) {
    if (_visibleExtent == value) return;
    _visibleExtent = value;
    markNeedsLayout();
  }

  @override
  void performLayout() {
    final clampedVisible = _visibleExtent.clamp(0.0, _scrollExtent);
    final paintedExtent = clampedVisible.clamp(
      0.0,
      constraints.remainingPaintExtent,
    );
    final cacheExtent = calculateCacheOffset(
      constraints,
      from: 0.0,
      to: _scrollExtent,
    );
    geometry = SliverGeometry(
      scrollExtent: _scrollExtent,
      paintExtent: paintedExtent,
      layoutExtent: paintedExtent,
      maxPaintExtent: _scrollExtent,
      maxScrollObstructionExtent: clampedVisible,
      cacheExtent: cacheExtent,
      hitTestExtent: 0.0,
      visible: false,
    );
  }
}

/// Unified floating frosted pill `AppBar` for desktop & standalone scaffolds.
class SleraDesktopAppBar extends StatelessWidget implements PreferredSizeWidget {
  const SleraDesktopAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.leading,
    this.leadingWidth,
    this.automaticallyImplyLeading = true,
    this.actions,
    this.sidePadding = AppSpacing.screenPadding,
    this.actionGap = AppSpacing.sm,
    this.toolbarHeight = 74.0,
    this.maxWidth,
    this.glassColor,
    this.borderColor,
    this.foregroundColor,
    this.includeTopSafeArea = true,
  }) : assert(title != null || titleWidget != null);

  final String? title;
  final Widget? titleWidget;
  final Widget? leading;
  final double? leadingWidth;
  final bool automaticallyImplyLeading;
  final List<Widget>? actions;
  final double sidePadding;
  final double actionGap;
  final double toolbarHeight;
  final double? maxWidth;
  final Color? glassColor;
  final Color? borderColor;
  final Color? foregroundColor;
  final bool includeTopSafeArea;

  @override
  Size get preferredSize => Size.fromHeight(toolbarHeight);

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: includeTopSafeArea,
      bottom: false,
      child: SleraFloatingPillBar(
        title: title,
        titleWidget: titleWidget,
        leading: leading,
        automaticallyImplyLeading: automaticallyImplyLeading,
        actions: actions,
        sidePadding: sidePadding,
        actionGap: actionGap,
        maxWidth: maxWidth,
        glassColor: glassColor,
        borderColor: borderColor,
        foregroundColor: foregroundColor,
        bottomPadding: 8.0,
      ),
    );
  }
}

/// Transparent pinned top safe-area guard so a pinned [SliverSleraTabBarDelegate]
/// stops cleanly beneath the status bar/notch when a floating [SleraSliverAppBar]
/// hides on downward scroll. Zero height on web/desktop.
class SleraTopSafeAreaSliver extends StatelessWidget {
  const SleraTopSafeAreaSliver({super.key});

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;
    if (topInset <= 0) {
      return const SliverToBoxAdapter(child: SizedBox.shrink());
    }
    return SliverPersistentHeader(
      pinned: true,
      delegate: _SleraTopSafeAreaDelegate(height: topInset),
    );
  }
}

class _SleraTopSafeAreaDelegate extends SliverPersistentHeaderDelegate {
  const _SleraTopSafeAreaDelegate({required this.height});

  final double height;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return IgnorePointer(child: SizedBox(height: height));
  }

  @override
  bool shouldRebuild(covariant _SleraTopSafeAreaDelegate oldDelegate) {
    return oldDelegate.height != height;
  }
}

/// Unified floating frosted pill sliver header that hides when scrolling down
/// and snaps back smoothly when scrolling up across all Slera pages.
///
/// Built directly on [SliverPersistentHeader] so zero Material or OpacityLayer
/// sits above [SleraLiquidGlass]'s [BackdropFilter].
class SleraSliverAppBar extends StatefulWidget {
  const SleraSliverAppBar({
    super.key,
    this.title,
    this.titleWidget,
    this.leading,
    this.leadingWidth,
    this.automaticallyImplyLeading = true,
    this.actions,
    this.sidePadding = AppSpacing.screenPadding,
    this.actionGap = AppSpacing.sm,
    this.pinned = false,
    this.floating = true,
    this.snap = true,
    this.includeTopSafeArea = true,
    this.maxWidth,
  }) : assert(title != null || titleWidget != null);

  final String? title;
  final Widget? titleWidget;
  final Widget? leading;
  final double? leadingWidth;
  final bool automaticallyImplyLeading;
  final List<Widget>? actions;
  final double sidePadding;
  final double actionGap;
  final bool pinned;
  final bool floating;
  final bool snap;
  final bool includeTopSafeArea;
  final double? maxWidth;

  @override
  State<SleraSliverAppBar> createState() => _SleraSliverAppBarState();
}

class _SleraSliverAppBarState extends State<SleraSliverAppBar>
    with TickerProviderStateMixin {
  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final effectiveLeading = widget.leading ??
        ((widget.automaticallyImplyLeading &&
                (ModalRoute.of(context)?.impliesAppBarDismissal ?? false))
            ? const SleraBackButton()
            : null);
    final hasLeading = effectiveLeading != null;
    final spacedActions = _spaceAppBarActions(widget.actions, widget.actionGap);
    final topPadding =
        widget.includeTopSafeArea ? MediaQuery.paddingOf(context).top : 0.0;

    final pill = Padding(
      padding: EdgeInsets.fromLTRB(
        widget.sidePadding,
        8.0,
        widget.sidePadding,
        6.0,
      ),
      child: Align(
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: widget.maxWidth ?? double.infinity,
          ),
          child: SleraLiquidGlass(
            isPill: true,
            height: 58.0,
            padding: EdgeInsets.fromLTRB(
              hasLeading ? 8.0 : 16.0,
              0.0,
              8.0,
              0.0,
            ),
            child: Row(
              children: [
                if (hasLeading) ...[
                  effectiveLeading,
                  const SizedBox(width: AppSpacing.xs),
                ],
                Expanded(
                  child: DefaultTextStyle.merge(
                    style: AppTypography.title3Emphasized.copyWith(
                      color: ext.textPrimary,
                      letterSpacing: -0.4,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    child: widget.titleWidget ??
                        Text(
                          widget.title!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  ),
                ),
                if (spacedActions != null && spacedActions.isNotEmpty) ...[
                  const SizedBox(width: AppSpacing.xs),
                  Flexible(
                    flex: 0,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: spacedActions,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    return SliverPersistentHeader(
      pinned: widget.pinned,
      floating: widget.floating,
      delegate: _SleraFloatingPillHeaderDelegate(
        topPadding: topPadding,
        toolbarHeight: 72.0,
        snapEnabled: widget.floating && widget.snap,
        vsync: (widget.floating && widget.snap) ? this : null,
        child: pill,
      ),
    );
  }
}

class _SleraFloatingPillHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _SleraFloatingPillHeaderDelegate({
    required this.topPadding,
    required this.toolbarHeight,
    required this.snapEnabled,
    required this.vsync,
    required this.child,
  });

  final double topPadding;
  final double toolbarHeight;
  final bool snapEnabled;
  @override
  final TickerProvider? vsync;
  final Widget child;

  double get _extent => topPadding + toolbarHeight;

  @override
  double get minExtent => _extent;

  @override
  double get maxExtent => _extent;

  @override
  FloatingHeaderSnapConfiguration? get snapConfiguration =>
      (snapEnabled && vsync != null)
          ? FloatingHeaderSnapConfiguration(
              curve: AppAnimations.springCurve,
              duration: AppAnimations.base,
            )
          : null;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return SizedBox(
      height: _extent,
      child: Padding(
        padding: EdgeInsets.only(top: topPadding),
        child: child,
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _SleraFloatingPillHeaderDelegate oldDelegate) {
    return oldDelegate.topPadding != topPadding ||
        oldDelegate.toolbarHeight != toolbarHeight ||
        oldDelegate.snapEnabled != snapEnabled ||
        oldDelegate.vsync != vsync ||
        oldDelegate.child != child;
  }
}
