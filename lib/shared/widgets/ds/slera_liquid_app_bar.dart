import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/app_spacing.dart';
import 'slera_liquid_glass.dart';

/// Unified Liquid Native v3.0 floating frosted header capsule.
/// Inspired by clean pill topbars with Apple-grade optical specular depth.
class SleraLiquidAppBar extends StatelessWidget {
  const SleraLiquidAppBar({
    super.key,
    this.leading,
    this.center,
    this.trailing,
    this.height = 56.0,
    this.maxWidth = 1280.0,
    this.outerHorizontalPadding = AppSpacing.md,
    this.outerTopPadding = AppSpacing.sm,
    this.innerHorizontalPadding = AppSpacing.base,
  });

  final Widget? leading;
  final Widget? center;
  final Widget? trailing;
  final double height;
  final double maxWidth;
  final double outerHorizontalPadding;
  final double outerTopPadding;
  final double innerHorizontalPadding;

  @override
  Widget build(BuildContext context) {
    final topInset = MediaQuery.paddingOf(context).top;

    return Padding(
      padding: EdgeInsets.only(
        top: topInset + outerTopPadding,
        left: outerHorizontalPadding,
        right: outerHorizontalPadding,
      ),
      child: Align(
        alignment: Alignment.topCenter,
        heightFactor: 1.0,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: SleraLiquidGlass(
            isPill: true,
            height: height,
            padding: EdgeInsets.fromLTRB(
              leading != null ? 7.0 : innerHorizontalPadding,
              0.0,
              trailing != null ? 7.0 : innerHorizontalPadding,
              0.0,
            ),
            child: Row(
              children: [
                ?leading,
                if (center != null)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                      ),
                      child: Center(child: center),
                    ),
                  )
                else
                  const SizedBox(width: AppSpacing.xs),
                if (trailing != null)
                  Expanded(
                    flex: center == null ? 1 : 0,
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: trailing!,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
