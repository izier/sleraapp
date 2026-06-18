import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class BumbuBackButton extends StatelessWidget {
  const BumbuBackButton({super.key, this.onPressed, this.color, this.tooltip});

  final VoidCallback? onPressed;
  final Color? color;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      icon: Icon(CupertinoIcons.back, color: color),
      tooltip: tooltip ?? MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: onPressed ?? () => Navigator.of(context).maybePop(),
    );
  }
}
