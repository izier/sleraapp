import 'package:material_ui/material_ui.dart';

import '../../../app/theme/tokens/app_colors.dart';
import '../../../app/theme/tokens/app_icons.dart';
import '../../../core/monetization/ai_credit_policy.dart';
import '../../../l10n/app_localizations.dart';

class UserTierBadge extends StatelessWidget {
  const UserTierBadge({super.key, required this.tier, this.size = 18});

  final SubscriptionTier tier;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = UserTierBadgeStyle.forTier(tier);
    if (style == null) return const SizedBox.shrink();

    return Tooltip(
      message: style.tooltip(AppLocalizations.of(context)!),
      child: AppIcon(
        AppIcons.verifiedSeal,
        selected: true,
        size: size,
        color: style.color,
      ),
    );
  }
}

class UserTierBadgeStyle {
  const UserTierBadgeStyle._({required this.color, required this.tooltip});

  final Color color;
  final String Function(AppLocalizations t) tooltip;

  static const plus = UserTierBadgeStyle._(
    color: AppColors.tierPlus,
    tooltip: _plusTooltip,
  );

  static const pro = UserTierBadgeStyle._(
    color: AppColors.tierPro,
    tooltip: _proTooltip,
  );

  static UserTierBadgeStyle? forTier(SubscriptionTier tier) {
    return switch (tier) {
      SubscriptionTier.free => null,
      SubscriptionTier.plus => plus,
      SubscriptionTier.pro => pro,
    };
  }

  static String _plusTooltip(AppLocalizations t) => t.userTierBadgePlus;
  static String _proTooltip(AppLocalizations t) => t.userTierBadgePro;
}
