import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';
import '../../../app/router/route_names.dart';
import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../l10n/app_localizations.dart';
import '../loading/apple_loading_indicator.dart';

/// Semantic variants for [SleraToast].
enum SleraToastVariant { success, error, warning, info, loading }

/// A floating top HUD capsule toast for Slera.
///
/// Unified transient feedback component aligned with Slera design tokens,
/// full localization, and openable context navigation:
/// - Floats at the top beneath the system status bar (no bottom-nav occlusion).
/// - Capsule geometry (`SleraShapes.pill`) with `AppColors`, `AppTypography`,
///   and `AppSpacing` tokens.
/// - Supports contextual openable actions (`onAction` or `openRoute` + `openExtra`)
///   with full-capsule tap and trailing action pill.
/// - Safe across route pops (falls back to `rootNavigatorKey` overlay) and
///   widget test teardown (timer owned by widget state and cancelled on dispose).
class SleraToast {
  SleraToast._();

  static OverlayEntry? _currentEntry;
  static VoidCallback? _cancelCurrentTimer;

  /// Show a toast with customizable variant and optional openable context.
  static void show(
    BuildContext context, {
    required String message,
    SleraToastVariant variant = SleraToastVariant.info,
    Duration duration = const Duration(milliseconds: 2800),
    String? actionLabel,
    VoidCallback? onAction,
    String? openRoute,
    Object? openExtra,
  }) {
    dismiss();

    final effectiveContext = context.mounted
        ? context
        : (rootNavigatorKey.currentContext ?? context);

    final overlay =
        (context.mounted
            ? Overlay.maybeOf(context, rootOverlay: true)
            : null) ??
        rootNavigatorKey.currentState?.overlay ??
        (effectiveContext.mounted
            ? Overlay.maybeOf(effectiveContext, rootOverlay: true)
            : null);

    final resolvedAction =
        onAction ??
        (openRoute != null
            ? () => _navigateToRoute(effectiveContext, openRoute, openExtra)
            : null);

    final resolvedLabel =
        actionLabel ??
        (resolvedAction != null
            ? (effectiveContext.mounted
                  ? (AppLocalizations.of(effectiveContext)?.tapToView ?? 'View')
                  : 'View')
            : null);

    if (overlay == null) {
      if (effectiveContext.mounted) {
        final messenger = ScaffoldMessenger.maybeOf(effectiveContext);
        messenger?.hideCurrentSnackBar();
        messenger?.showSnackBar(
          SnackBar(
            content: Text(message),
            duration: duration,
            action: (resolvedLabel != null && resolvedAction != null)
                ? SnackBarAction(
                    label: resolvedLabel,
                    onPressed: resolvedAction,
                  )
                : null,
          ),
        );
      }
      return;
    }

    HapticFeedback.lightImpact();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (overlayContext) => _SleraToastWidget(
        message: message,
        variant: variant,
        duration: duration,
        actionLabel: resolvedLabel,
        onAction: resolvedAction,
        isRouteAction: openRoute != null || actionLabel == null,
        onRegisterTimerCancel: (cancelFn) {
          _cancelCurrentTimer = cancelFn;
        },
        onDismiss: () {
          if (_currentEntry == entry) {
            dismiss();
          }
        },
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);
  }

  /// Show a success toast.
  static void success(
    BuildContext context,
    String message, {
    Duration duration = const Duration(milliseconds: 2800),
    String? actionLabel,
    VoidCallback? onAction,
    String? openRoute,
    Object? openExtra,
  }) {
    show(
      context,
      message: message,
      variant: SleraToastVariant.success,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
      openRoute: openRoute,
      openExtra: openExtra,
    );
  }

  /// Show an error toast.
  static void error(
    BuildContext context,
    String message, {
    Duration duration = const Duration(milliseconds: 3200),
    String? actionLabel,
    VoidCallback? onAction,
    String? openRoute,
    Object? openExtra,
  }) {
    show(
      context,
      message: message,
      variant: SleraToastVariant.error,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
      openRoute: openRoute,
      openExtra: openExtra,
    );
  }

  /// Show a warning toast.
  static void warning(
    BuildContext context,
    String message, {
    Duration duration = const Duration(milliseconds: 3000),
    String? actionLabel,
    VoidCallback? onAction,
    String? openRoute,
    Object? openExtra,
  }) {
    show(
      context,
      message: message,
      variant: SleraToastVariant.warning,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
      openRoute: openRoute,
      openExtra: openExtra,
    );
  }

  /// Show an info toast.
  static void info(
    BuildContext context,
    String message, {
    Duration duration = const Duration(milliseconds: 2800),
    String? actionLabel,
    VoidCallback? onAction,
    String? openRoute,
    Object? openExtra,
  }) {
    show(
      context,
      message: message,
      variant: SleraToastVariant.info,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
      openRoute: openRoute,
      openExtra: openExtra,
    );
  }

  /// Show a loading/progress toast.
  static void loading(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 30),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      variant: SleraToastVariant.loading,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  /// Dismiss currently displayed toast if present.
  static void dismiss() {
    _cancelCurrentTimer?.call();
    _cancelCurrentTimer = null;
    if (_currentEntry != null) {
      try {
        _currentEntry?.remove();
      } catch (_) {}
      _currentEntry = null;
    }
  }

  static void _navigateToRoute(
    BuildContext fallbackContext,
    String route,
    Object? extra,
  ) {
    final navContext =
        rootNavigatorKey.currentContext ??
        (fallbackContext.mounted ? fallbackContext : null);
    if (navContext == null || !navContext.mounted) return;

    try {
      // Pop any active modal dialogs or modal bottom sheets (PopupRoute)
      // so the destination screen/tab is immediately visible to the user.
      final rootNavState = rootNavigatorKey.currentState;
      if (rootNavState != null && rootNavState.canPop()) {
        rootNavState.popUntil((r) => r is! PopupRoute);
      } else if (fallbackContext.mounted) {
        final fallbackNav =
            Navigator.maybeOf(fallbackContext, rootNavigator: true);
        if (fallbackNav != null && fallbackNav.canPop()) {
          fallbackNav.popUntil((r) => r is! PopupRoute);
        }
      }

      final router = GoRouter.of(navContext);
      final isShellBranchRoot =
          route == RouteNames.home ||
          route.startsWith('${RouteNames.kitchen}?') ||
          route == RouteNames.kitchen ||
          route == RouteNames.activity ||
          route == RouteNames.chat ||
          route == RouteNames.profile;
      if (isShellBranchRoot) {
        router.go(route, extra: extra);
      } else {
        router.push(route, extra: extra);
      }
    } catch (e) {
      debugPrint('SleraToast _navigateToRoute failed: $e');
    }
  }
}

class _SleraToastWidget extends StatefulWidget {
  const _SleraToastWidget({
    required this.message,
    required this.variant,
    required this.duration,
    required this.onDismiss,
    required this.onRegisterTimerCancel,
    this.actionLabel,
    this.onAction,
    this.isRouteAction = false,
  });

  final String message;
  final SleraToastVariant variant;
  final Duration duration;
  final VoidCallback onDismiss;
  final ValueChanged<VoidCallback> onRegisterTimerCancel;
  final String? actionLabel;
  final VoidCallback? onAction;
  final bool isRouteAction;

  @override
  State<_SleraToastWidget> createState() => _SleraToastWidgetState();
}

class _SleraToastWidgetState extends State<_SleraToastWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;
  Timer? _dismissTimer;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: AppAnimations.medium,
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: AppAnimations.enter,
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, -0.4), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _controller,
            curve: AppAnimations.springCurve,
          ),
        );

    widget.onRegisterTimerCancel(_cancelTimer);
    _dismissTimer = Timer(widget.duration, () {
      if (mounted) {
        widget.onDismiss();
      }
    });

    _controller.forward();
  }

  void _cancelTimer() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
  }

  @override
  void dispose() {
    _cancelTimer();
    _controller.dispose();
    super.dispose();
  }

  void _triggerAction() {
    if (widget.onAction == null) return;
    _cancelTimer();
    final callback = widget.onAction!;
    widget.onDismiss();
    callback();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final appTheme = theme.extension<AppThemeExtension>();
    final topPadding = MediaQuery.paddingOf(context).top;

    final bgColor =
        appTheme?.cardColor ??
        (isDark ? AppColors.surfaceAltDark : AppColors.cardLight);
    final textColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;
    final borderColor = isDark ? AppColors.borderDark : AppColors.borderLight;
    final shadowColor = isDark
        ? AppColors.cardShadowDark
        : AppColors.cardShadowLight;

    final hasAction = widget.actionLabel != null && widget.onAction != null;

    return Positioned(
      top: topPadding + AppSpacing.sm,
      left: AppSpacing.md,
      right: AppSpacing.md,
      child: Align(
        alignment: Alignment.topCenter,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Dismissible(
              key: const ValueKey('slera_toast_dismissible'),
              direction: DismissDirection.up,
              onDismissed: (_) => widget.onDismiss(),
              child: Material(
                color: AppColors.transparent,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: hasAction ? _triggerAction : null,
                  child: Container(
                    constraints: const BoxConstraints(
                      maxWidth: 440.0,
                      minHeight: AppSpacing.hitTarget,
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.sm + 2,
                    ),
                    decoration: ShapeDecoration(
                      color: bgColor,
                      shape: SleraShapes.pill(
                        side: BorderSide(color: borderColor, width: 0.5),
                      ),
                      shadows: [
                        BoxShadow(
                          color: shadowColor,
                          blurRadius: AppSpacing.md,
                          offset: const Offset(0, AppSpacing.xs),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildLeadingIndicator(),
                        const SizedBox(width: AppSpacing.sm + 2),
                        Flexible(
                          child: Text(
                            widget.message,
                            style: AppTypography.subheadlineEmphasized.copyWith(
                              color: textColor,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (hasAction) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm + 2,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: ShapeDecoration(
                              color: AppColors.primary.withValues(
                                alpha: isDark ? 0.18 : 0.10,
                              ),
                              shape: SleraShapes.pill(),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.actionLabel!,
                                  style: AppTypography.footnoteEmphasized
                                      .copyWith(color: AppColors.primary),
                                ),
                                if (widget.isRouteAction) ...[
                                  const SizedBox(width: 2),
                                  const Icon(
                                    CupertinoIcons.chevron_right,
                                    size: 12,
                                    color: AppColors.primary,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeadingIndicator() {
    if (widget.variant == SleraToastVariant.loading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: Center(child: AppleSmallLoadingIndicator()),
      );
    }
    return Icon(_resolveIcon(), color: _resolveIconColor(), size: 20.0);
  }

  IconData _resolveIcon() {
    switch (widget.variant) {
      case SleraToastVariant.success:
        return CupertinoIcons.checkmark_circle_fill;
      case SleraToastVariant.error:
        return CupertinoIcons.xmark_circle_fill;
      case SleraToastVariant.warning:
        return CupertinoIcons.exclamationmark_triangle_fill;
      case SleraToastVariant.info:
      case SleraToastVariant.loading:
        return CupertinoIcons.info_circle_fill;
    }
  }

  Color _resolveIconColor() {
    switch (widget.variant) {
      case SleraToastVariant.success:
        return AppColors.success;
      case SleraToastVariant.error:
        return AppColors.error;
      case SleraToastVariant.warning:
        return AppColors.warning;
      case SleraToastVariant.info:
      case SleraToastVariant.loading:
        return AppColors.info;
    }
  }
}
