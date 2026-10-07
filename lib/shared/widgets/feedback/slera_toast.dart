import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/theme/tokens/app_animations.dart';
import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_spacing.dart';

/// Semantic variants for [SleraToast].
enum SleraToastVariant {
  success,
  error,
  warning,
  info,
}

/// A floating top HUD capsule toast for Slera.
///
/// Designed to eliminate bottom-nav occlusion caused by legacy SnackBars:
/// - Floats at the top beneath the system status bar.
/// - Capsule geometry with Cupertino semantic icons.
/// - Dismissible via swipe-up gesture or automatic timer.
/// - Haptic feedback on presentation.
class SleraToast {
  static OverlayEntry? _currentEntry;
  static Timer? _dismissTimer;

  /// Show a toast with customizable variant.
  static void show(
    BuildContext context, {
    required String message,
    SleraToastVariant variant = SleraToastVariant.info,
    Duration duration = const Duration(milliseconds: 2800),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    dismiss();

    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;

    HapticFeedback.lightImpact();

    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _SleraToastWidget(
        message: message,
        variant: variant,
        actionLabel: actionLabel,
        onAction: onAction,
        onDismiss: () => dismiss(),
      ),
    );

    _currentEntry = entry;
    overlay.insert(entry);

    _dismissTimer = Timer(duration, () {
      dismiss();
    });
  }

  /// Show a success toast.
  static void success(
    BuildContext context,
    String message, {
    Duration duration = const Duration(milliseconds: 2800),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      variant: SleraToastVariant.success,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  /// Show an error toast.
  static void error(
    BuildContext context,
    String message, {
    Duration duration = const Duration(milliseconds: 3200),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      variant: SleraToastVariant.error,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  /// Show a warning toast.
  static void warning(
    BuildContext context,
    String message, {
    Duration duration = const Duration(milliseconds: 3000),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      variant: SleraToastVariant.warning,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  /// Show an info toast.
  static void info(
    BuildContext context,
    String message, {
    Duration duration = const Duration(milliseconds: 2800),
    String? actionLabel,
    VoidCallback? onAction,
  }) {
    show(
      context,
      message: message,
      variant: SleraToastVariant.info,
      duration: duration,
      actionLabel: actionLabel,
      onAction: onAction,
    );
  }

  /// Dismiss currently displayed toast if present.
  static void dismiss() {
    _dismissTimer?.cancel();
    _dismissTimer = null;
    _currentEntry?.remove();
    _currentEntry = null;
  }
}

class _SleraToastWidget extends StatefulWidget {
  const _SleraToastWidget({
    required this.message,
    required this.variant,
    required this.onDismiss,
    this.actionLabel,
    this.onAction,
  });

  final String message;
  final SleraToastVariant variant;
  final VoidCallback onDismiss;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  State<_SleraToastWidget> createState() => _SleraToastWidgetState();
}

class _SleraToastWidgetState extends State<_SleraToastWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: AppAnimations.enter,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, -0.4),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: AppAnimations.springCurve,
    ));

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _dismissWithAnimation() {
    _controller.reverse().then((_) {
      if (mounted) widget.onDismiss();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final topPadding = MediaQuery.paddingOf(context).top;

    final iconData = _resolveIcon();
    final iconColor = _resolveIconColor();

    final bgColor = isDark
        ? const Color(0xFF1E1E20)
        : const Color(0xFFFFFFFF);
    final textColor = isDark
        ? AppColors.textPrimaryDark
        : AppColors.textPrimary;
    final borderColor = isDark
        ? AppColors.borderDark
        : AppColors.borderLight;

    return Positioned(
      top: topPadding + 8.0,
      left: 16.0,
      right: 16.0,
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
                color: Colors.transparent,
                child: Container(
                  constraints: const BoxConstraints(
                    maxWidth: 420.0,
                    minHeight: AppSpacing.hitTarget,
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 10.0,
                  ),
                  decoration: ShapeDecoration(
                    color: bgColor,
                    shape: StadiumBorder(
                      side: BorderSide(color: borderColor, width: 0.5),
                    ),
                    shadows: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.40 : 0.08),
                        blurRadius: 16.0,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(iconData, color: iconColor, size: 20.0),
                      const SizedBox(width: 10.0),
                      Flexible(
                        child: Text(
                          widget.message,
                          style: TextStyle(
                            fontSize: 14.0,
                            fontWeight: FontWeight.w600,
                            color: textColor,
                            letterSpacing: -0.1,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (widget.actionLabel != null && widget.onAction != null) ...[
                        const SizedBox(width: 8.0),
                        GestureDetector(
                          onTap: () {
                            _dismissWithAnimation();
                            widget.onAction!();
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4.0),
                            child: Text(
                              widget.actionLabel!,
                              style: const TextStyle(
                                fontSize: 14.0,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary,
                              ),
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
        ),
      ),
    );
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
        return AppColors.info;
    }
  }
}
