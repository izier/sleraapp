import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

import '../../../app/theme/tokens/app_radius.dart';

class RecipeImage extends StatelessWidget {
  const RecipeImage({
    super.key,
    this.url,
    this.width,
    this.height,
    this.borderRadius,
    this.fit = BoxFit.cover,
  });

  final String? url;
  final double? width;
  final double? height;
  final BorderRadius? borderRadius;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final radius = borderRadius ?? AppRadius.cardRadius;

    Widget placeholder = Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
        borderRadius: radius,
      ),
      child: Center(
        child: Icon(
          CupertinoIcons.flame_fill,
          color: theme.colorScheme.primary.withValues(alpha: 0.4),
          size: (width ?? 40) * 0.4,
        ),
      ),
    );

    if (url == null || url!.isEmpty) {
      return placeholder;
    }

    return ClipRRect(
      borderRadius: radius,
      child: Image.network(
        url!,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) => placeholder,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) return child;
          return placeholder;
        },
      ),
    );
  }
}
