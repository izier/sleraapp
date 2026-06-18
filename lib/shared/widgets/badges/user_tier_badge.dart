import 'package:flutter/material.dart';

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
      child: Icon(Icons.verified_rounded, size: size, color: style.color),
    );
  }
}

class UserTierBadgeStyle {
  const UserTierBadgeStyle._({required this.color, required this.tooltip});

  final Color color;
  final String Function(AppLocalizations t) tooltip;

  static const plus = UserTierBadgeStyle._(
    color: Color(0xFF1D9BF0),
    tooltip: _plusTooltip,
  );

  static const pro = UserTierBadgeStyle._(
    color: Color(0xFFFFB300),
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
