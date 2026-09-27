import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../providers/social_provider.dart';

class ProfileHeader extends ConsumerWidget {
  const ProfileHeader({
    super.key,
    required this.user,
    required this.recipeCount,
  });

  final AppUser user;
  final int recipeCount;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final statsAsync = ref.watch(userStatsProvider(user.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── TOP ROW: Avatar on left, Stats on right ──────────────────────────
        Row(
          children: [
            UserAvatar(url: user.avatarUrl, radius: 40),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: statsAsync.when(
                data: (stats) => Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatItem(label: t.statRecipes, value: recipeCount),
                    _StatItem(
                      label: t.statFollowers,
                      value: stats.followers,
                      onTap: () => context.push(
                        '/profile/followers/${user.id}?title=${t.statFollowers}',
                      ),
                    ),
                    _StatItem(
                      label: t.statFollowing,
                      value: stats.following,
                      onTap: () => context.push(
                        '/profile/following/${user.id}?title=${t.statFollowing}',
                      ),
                    ),
                  ],
                ),
                loading: () => const AppleLinearProgressIndicator(),
                error: (_, _) => const SizedBox.shrink(),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.md),

        // ── PROFILE DETAILS: Name, Tier Badge, @username, Bio, Chips ──────────
        Row(
          children: [
            Flexible(
              child: Text(
                user.displayName.isEmpty ? user.email : user.displayName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 4),
            UserTierBadge(tier: user.subscriptionTier, size: 18),
          ],
        ),
        if (user.username.isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            '@${user.username}',
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (user.bio?.isNotEmpty == true ||
            user.location?.isNotEmpty == true ||
            user.website?.isNotEmpty == true) ...[
          const SizedBox(height: AppSpacing.xs),
          _ProfileDetails(user: user),
        ],
        const SizedBox(height: AppSpacing.md),

        // ── ACTION BUTTONS: [ Edit Profile ] + [ Share Profile ] ─────────────
        Row(
          children: [
            Expanded(
              child: FilledButton.tonal(
                style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  foregroundColor: theme.colorScheme.onSurface,
                  shape: const RoundedRectangleBorder(
                    borderRadius: AppRadius.buttonRadius,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                ),
                onPressed: () => context.push(RouteNames.editProfile),
                child: Text(
                  t.editProfile,
                  style: AppTypography.buttonMedium.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SleraIconButton.tonal(
              icon: CupertinoIcons.share,
              tooltip: 'Share Profile',
              onPressed: () {
                final handle =
                    user.username.isNotEmpty ? user.username : user.id;
                Clipboard.setData(
                  ClipboardData(text: 'https://slera.app/@$handle'),
                );
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Profile link copied to clipboard'),
                    duration: Duration(seconds: 2),
                  ),
                );
              },
            ),
          ],
        ),
      ],
    );
  }
}

class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value, this.onTap});

  final String label;
  final int value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text('$value', style: AppTypography.title3Emphasized),
            const SizedBox(height: 2),
            Text(
              label,
              textAlign: TextAlign.center,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProfileDetails extends StatelessWidget {
  const _ProfileDetails({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (user.bio?.isNotEmpty == true) ...[
          Text(user.bio!, style: AppTypography.subheadline),
          const SizedBox(height: AppSpacing.xs),
        ],
        if (user.location?.isNotEmpty == true ||
            user.website?.isNotEmpty == true)
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              if (user.location?.isNotEmpty == true)
                _InfoItem(icon: CupertinoIcons.location, text: user.location!),
              if (user.website?.isNotEmpty == true)
                InkWell(
                  onTap: () => launchUrl(
                    Uri.parse(
                      user.website!.startsWith('http')
                          ? user.website!
                          : 'https://${user.website!}',
                    ),
                  ),
                  child: _InfoItem(
                    icon: CupertinoIcons.link,
                    text: user.website!,
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          icon,
          size: 14,
          color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
        ),
        const SizedBox(width: 4),
        Text(
          text,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.8),
          ),
        ),
      ],
    );
  }
}
