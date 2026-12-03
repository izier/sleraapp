import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../../chat/presentation/pages/profile_picture_viewer_page.dart';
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
    final ext = AppThemeExtension.of(context);
    final statsAsync = ref.watch(userStatsProvider(user.id));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── TOP ROW: Avatar on left, Stats on right ──────────────────────────
        Row(
          children: [
            Hero(
              tag: 'profile_avatar_${user.id}',
              child: UserAvatar(
                url: user.avatarUrl,
                radius: 40,
                onTap: UserAvatar.hasImage(user.avatarUrl)
                    ? () => ProfilePictureViewerPage.show(
                        context,
                        imageUrl: user.avatarUrl!.trim(),
                        heroTag: 'profile_avatar_${user.id}',
                        title: user.displayName.isEmpty
                            ? user.email
                            : user.displayName,
                      )
                    : null,
              ),
            ),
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
                loading: () => Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _StatItem(label: t.statRecipes, value: recipeCount),
                    _StatItem(label: t.statFollowers, value: 0),
                    _StatItem(label: t.statFollowing, value: 0),
                  ],
                ),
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
                style: AppTypography.headline.copyWith(color: ext.textPrimary),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            UserTierBadge(tier: user.subscriptionTier, size: 18),
          ],
        ),
        if (user.username.isNotEmpty) ...[
          const SizedBox(height: AppSpacing.xxs),
          Text(
            '@${user.username}',
            style: AppTypography.caption1.copyWith(color: ext.textSecondary),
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
              child: SleraButton.tonal(
                label: t.editProfile,
                size: SleraButtonSize.regular,
                width: double.infinity,
                onPressed: () => context.push(RouteNames.editProfile),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            SleraIconButton.tonal(
              appIcon: AppIcons.share,
              size: SleraIconButtonSize.medium,
              tooltip: t.shareProfile,
              onPressed: () {
                final handle = user.username.isNotEmpty
                    ? user.username
                    : user.id;
                Clipboard.setData(
                  ClipboardData(text: 'https://slera.web.app/@$handle'),
                );
                SleraToast.success(context, t.profileLinkCopied);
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
    final ext = AppThemeExtension.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm,
          vertical: AppSpacing.xs,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(
              '$value',
              style: AppTypography.title3Emphasized.copyWith(
                color: ext.textPrimary,
              ),
            ),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              label,
              textAlign: TextAlign.center,
              style: AppTypography.caption2.copyWith(color: ext.textSecondary),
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
    final ext = AppThemeExtension.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (user.bio?.isNotEmpty == true) ...[
          Text(
            user.bio!,
            style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
        if (user.location?.isNotEmpty == true ||
            user.website?.isNotEmpty == true)
          Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.xs,
            children: [
              if (user.location?.isNotEmpty == true)
                _InfoItem(icon: AppIcons.location, text: user.location!),
              if (user.website?.isNotEmpty == true)
                InkWell(
                  borderRadius: AppRadius.xsRadius,
                  onTap: () => launchUrl(
                    Uri.parse(
                      user.website!.startsWith('http')
                          ? user.website!
                          : 'https://${user.website!}',
                    ),
                  ),
                  child: _InfoItem(icon: AppIcons.link, text: user.website!),
                ),
            ],
          ),
      ],
    );
  }
}

class _InfoItem extends StatelessWidget {
  const _InfoItem({required this.icon, required this.text});

  final AppIconPair icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(icon, size: AppIconSize.inline, color: ext.textSecondary),
        const SizedBox(width: AppSpacing.xs),
        Flexible(
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption1.copyWith(color: ext.textSecondary),
          ),
        ),
      ],
    );
  }
}
