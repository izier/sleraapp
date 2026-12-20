import 'package:flutter/widgets.dart';

import 'slera_breakpoints.dart';

class AdaptiveContentWidth extends StatelessWidget {
  const AdaptiveContentWidth({
    super.key,
    required this.child,
    this.maxWidth,
    this.padding,
    this.alignment = Alignment.topCenter,
    this.shrinkWrapHeight = false,
  });

  final Widget child;
  final double? maxWidth;
  final EdgeInsetsGeometry? padding;
  final AlignmentGeometry alignment;
  final bool shrinkWrapHeight;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final resolvedMaxWidth =
            maxWidth ?? SleraBreakpoints.contentMaxWidthForWidth(viewportWidth);

        Widget content = Align(
          alignment: alignment,
          heightFactor: shrinkWrapHeight ? 1.0 : null,
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: resolvedMaxWidth),
            child: child,
          ),
        );

        final resolvedPadding = padding;
        if (resolvedPadding != null) {
          content = Padding(padding: resolvedPadding, child: content);
        }

        return content;
      },
    );
  }
}
