import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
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
  });
  final Widget child;
  final VoidCallback? onPressed;
  final Color? color;
  final Color? textColor;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final bool isSecondary;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isIOS = !kIsWeb && Platform.isIOS;

    if (isIOS) {
      return CupertinoButton(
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
    }

    if (isSecondary) {
      return OutlinedButton(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color ?? theme.colorScheme.primary,
          side: BorderSide(color: color ?? theme.colorScheme.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(borderRadius),
          ),
          padding: padding,
        ),
        child: child,
      );
    }

    return FilledButton(
      onPressed: onPressed,
      style: FilledButton.styleFrom(
        backgroundColor: color ?? theme.colorScheme.primary,
        foregroundColor: textColor ?? theme.colorScheme.onPrimary,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        padding: padding,
      ),
      child: child,
    );
  }
}
