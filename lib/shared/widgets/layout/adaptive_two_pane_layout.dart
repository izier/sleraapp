import 'package:flutter/widgets.dart';

import '../../../app/theme/tokens/app_spacing.dart';
import 'bumbu_breakpoints.dart';

enum CompactPane { primary, secondary }

class AdaptiveTwoPaneLayout extends StatelessWidget {
  const AdaptiveTwoPaneLayout({
    super.key,
    required this.primary,
    required this.secondary,
    this.compactPane = CompactPane.primary,
    this.primaryFlex = 3,
    this.secondaryFlex = 2,
    this.gap = AppSpacing.lg,
    this.secondaryMaxWidth = 520,
    this.minTwoPaneWidth,
  });

  final Widget primary;
  final Widget secondary;
  final CompactPane compactPane;
  final int primaryFlex;
  final int secondaryFlex;
  final double gap;
  final double secondaryMaxWidth;
  final double? minTwoPaneWidth;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final viewportWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final twoPaneWidth = minTwoPaneWidth ?? BumbuBreakpoints.mediumMax + 1;
        final canShowTwoPane =
            viewportWidth >= twoPaneWidth &&
            constraints.maxWidth >= twoPaneWidth &&
            primaryFlex > 0 &&
            secondaryFlex > 0;

        if (!canShowTwoPane) {
          return compactPane == CompactPane.primary ? primary : secondary;
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(flex: primaryFlex, child: primary),
            SizedBox(width: gap),
            Flexible(
              flex: secondaryFlex,
              child: Align(
                alignment: AlignmentDirectional.topStart,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: secondaryMaxWidth),
                  child: secondary,
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
