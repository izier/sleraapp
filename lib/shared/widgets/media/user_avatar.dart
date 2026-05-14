import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';

class UserAvatar extends StatelessWidget {
  const UserAvatar({
    super.key,
    this.url,
    this.radius = 20,
    this.borderWidth = 0,
    this.borderColor,
  });

  final String? url;
  final double radius;
  final double borderWidth;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    Widget placeholder = CircleAvatar(
      radius: radius,
      backgroundColor: theme.colorScheme.primaryContainer,
      child: Icon(
        CupertinoIcons.person_fill,
        size: radius * 1.1,
        color: theme.colorScheme.primary,
      ),
    );

    Widget content;
    if (url != null && url!.isNotEmpty) {
      content = ClipOval(
        child: Image.network(
          url!,
          width: radius * 2,
          height: radius * 2,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => placeholder,
          loadingBuilder: (context, child, loadingProgress) {
            if (loadingProgress == null) return child;
            return placeholder;
          },
        ),
      );
    } else {
      content = placeholder;
    }

    if (borderWidth > 0) {
      return Container(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: borderColor ?? theme.colorScheme.surface,
            width: borderWidth,
          ),
        ),
        child: content,
      );
    }

    return content;
  }
}
