import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;

class AdaptiveButton extends StatelessWidget {
  const AdaptiveButton({
    super.key,
    required this.child,
    required this.onPressed,
    this.color,
    this.textColor,
    this.borderRadius = 12.0,
    this.padding,
    this.isSecondary = false,
    this.width,
    this.height,
  });
  final Widget child;
  final VoidCallback? onPressed;
  final Color? color;
  final Color? textColor;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool isSecondary;
  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIOS = !kIsWeb && Platform.isIOS;

    Widget button;

    if (isIOS) {
      button = CupertinoButton(
        padding:
            padding ?? const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        color: isSecondary ? null : (color ?? theme.colorScheme.primary),
        borderRadius: BorderRadius.circular(borderRadius),
        onPressed: onPressed,
        child: DefaultTextStyle.merge(
          style: TextStyle(
            color: isSecondary
                ? (color ?? theme.colorScheme.primary)
                : (textColor ?? theme.colorScheme.onPrimary),
            fontWeight: FontWeight.w600,
          ),
          child: child,
        ),
      );
    } else if (isSecondary) {
      button = OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color ?? theme.colorScheme.primary,
          side: BorderSide(color: color ?? theme.colorScheme.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          padding: padding,
          minimumSize: Size(0, height ?? 44),
        ),
        child: child,
      );
    } else {
      button = FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: color ?? theme.colorScheme.primary,
          foregroundColor: textColor ?? theme.colorScheme.onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          padding: padding,
          minimumSize: Size(0, height ?? 44),
        ),
        child: child,
      );
    }

    if (width != null || height != null) {
      return LayoutBuilder(
        builder: (context, constraints) {
          final effectiveWidth = (width == double.infinity)
              ? (constraints.hasBoundedWidth ? constraints.maxWidth : null)
              : width;
          final effectiveHeight = (height == double.infinity)
              ? (constraints.hasBoundedHeight ? constraints.maxHeight : null)
              : height;

          if (effectiveWidth != null || effectiveHeight != null) {
            return SizedBox(
              width: effectiveWidth,
              height: effectiveHeight,
              child: button,
            );
          }
          return button;
        },
      );
    }

    return button;
  }
}
