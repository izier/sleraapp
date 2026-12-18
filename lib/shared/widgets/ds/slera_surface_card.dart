import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../layout/slera_card.dart';

enum SleraSurfaceVariant { standard, stage, muted }

/// Clean `20px` card / `28px` stage wrapper.
class SleraSurfaceCard extends StatelessWidget {
  const SleraSurfaceCard({
    super.key,
    required this.child,
    this.variant = SleraSurfaceVariant.standard,
    this.padding,
    this.onTap,
    this.borderColor,
  });

  final Widget child;
  final SleraSurfaceVariant variant;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isStage = variant == SleraSurfaceVariant.stage;
    final isMuted = variant == SleraSurfaceVariant.muted;

    return SleraCard(
      variant: isMuted ? SleraCardVariant.filled : SleraCardVariant.elevated,
      borderRadius: isStage ? AppRadius.sheet : AppRadius.card,
      color: isMuted
          ? ext.bgGrouped
          : (isDark ? ext.cardColor : ext.surfaceElevatedColor),
      borderColor: borderColor ?? ext.borderHairline,
      padding: padding ?? EdgeInsets.all(isStage ? 24 : 20),
      onTap: onTap,
      child: child,
    );
  }
}
