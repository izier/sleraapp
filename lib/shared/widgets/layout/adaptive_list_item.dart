import 'package:bumbu/app/theme/tokens/app_typography.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'dart:io' show Platform;
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../../app/theme/tokens/app_spacing.dart';

class AdaptiveListItem extends StatelessWidget {
  const AdaptiveListItem({
    super.key,
    required this.title,
    this.subtitle,
    this.leading,
    this.trailing,
    this.onTap,
    this.contentPadding,
  });
  final Widget title;
  final Widget? subtitle;
  final Widget? leading;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry? contentPadding;

  @override
  Widget build(BuildContext context) {
    final isIOS = !kIsWeb && Platform.isIOS;

    if (isIOS) {
      return CupertinoListTile.notched(
        title: title,
        subtitle: subtitle,
        leading: leading,
        trailing: trailing ?? const CupertinoListTileChevron(),
        onTap: onTap,
        padding:
            contentPadding ??
            const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
      );
    }

    return ListTile(
      title: DefaultTextStyle.merge(
        style: AppTypography.subheadlineEmphasized,
        child: title,
      ),
      subtitle: subtitle != null
          ? DefaultTextStyle.merge(
              style: AppTypography.footnote,
              child: subtitle!,
            )
          : null,
      leading: leading,
      trailing: trailing,
      onTap: onTap,
      contentPadding: contentPadding,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}
