import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_router.dart';
import '../../../app/router/route_names.dart';
import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_shadows.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../l10n/app_localizations.dart';
import '../loading/loading_widgets.dart';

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
    Duration duration = AppAnimations.toastDuration,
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
    Duration duration = AppAnimations.toastDuration,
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
    Duration duration = AppAnimations.toastDuration,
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
    Duration duration = AppAnimations.toastDuration,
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
    Duration duration = AppAnimations.toastDuration,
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
        final fallbackNav = Navigator.maybeOf(
          fallbackContext,
          rootNavigator: true,
        );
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
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final topPadding = MediaQuery.paddingOf(context).top;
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
                      vertical: AppSpacing.base,
                    ),
                    decoration: ShapeDecoration(
                      color: ext.surfaceElevatedColor,
                      shape: SleraShapes.pill(
                        side: BorderSide(color: ext.borderHairline, width: 0.6),
                      ),
                      shadows: isDark
                          ? AppShadows.floatingNavDark
                          : AppShadows.floatingNav,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        _buildLeadingIndicator(ext),
                        const SizedBox(width: AppSpacing.base),
                        Flexible(
                          child: Text(
                            widget.message,
                            style: AppTypography.subheadlineEmphasized.copyWith(
                              color: ext.textPrimary,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (hasAction) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.base,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: ShapeDecoration(
                              color: ext.tonalBg,
                              shape: SleraShapes.pill(),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  widget.actionLabel!,
                                  style: AppTypography.footnoteEmphasized
                                      .copyWith(color: ext.primaryText),
                                ),
                                if (widget.isRouteAction) ...[
                                  const SizedBox(width: AppSpacing.xxs),
                                  AppIcon(
                                    AppIcons.forward,
                                    size: AppIconSize.micro,
                                    color: ext.primaryText,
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

  Widget _buildLeadingIndicator(AppThemeExtension ext) {
    if (widget.variant == SleraToastVariant.loading) {
      return const SizedBox(
        width: AppIconSize.control,
        height: AppIconSize.control,
        child: Center(child: AppleSmallLoadingIndicator()),
      );
    }
    return AppIcon(
      _resolveIcon(),
      selected: true,
      color: _resolveIconColor(ext),
      size: AppIconSize.control,
    );
  }

  AppIconPair _resolveIcon() {
    switch (widget.variant) {
      case SleraToastVariant.success:
        return AppIcons.checkCircle;
      case SleraToastVariant.error:
        return AppIcons.close;
      case SleraToastVariant.warning:
        return AppIcons.warning;
      case SleraToastVariant.info:
      case SleraToastVariant.loading:
        return AppIcons.info;
    }
  }

  Color _resolveIconColor(AppThemeExtension ext) {
    switch (widget.variant) {
      case SleraToastVariant.success:
        return ext.successText;
      case SleraToastVariant.error:
        return ext.errorText;
      case SleraToastVariant.warning:
        return ext.warningText;
      case SleraToastVariant.info:
      case SleraToastVariant.loading:
        return ext.infoText;
    }
  }
}
