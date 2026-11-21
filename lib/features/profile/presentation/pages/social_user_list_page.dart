import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../providers/social_provider.dart';

enum SocialListType { followers, following }

bool socialUserListUsesBoundedContentForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class SocialUserListPage extends ConsumerWidget {
  const SocialUserListPage({
    super.key,
    required this.title,
    required this.userId,
    required this.type,
  });
  final String title;
  final String userId;
  final SocialListType type;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = socialUserListUsesBoundedContentForWidth(width);
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final usersAsync = type == SocialListType.followers
        ? ref.watch(followersProvider(userId))
        : ref.watch(followingProvider(userId));

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverAppBar.large(
            backgroundColor: ext.bgColor,
            surfaceTintColor: AppColors.transparent,
            scrolledUnderElevation: 0,
            leadingWidth: SleraBackButton.appBarLeadingWidth,
            leading: const SleraBackButton(),
            title: Text(title),
          ),
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: AppSpacing.huge + MediaQuery.paddingOf(context).bottom,
            ),
            sliver: usersAsync.when(
              data: (users) {
                if (users.isEmpty) {
                  return AppEmptyState.empty(
                    useSliver: true,
                    iconPair: type == SocialListType.followers
                        ? AppIcons.people
                        : AppIcons.personAdd,
                    title: type == SocialListType.followers
                        ? t.noFollowersYet
                        : t.noFollowingYet,
                    message: type == SocialListType.followers
                        ? t.userHasNoFollowers
                        : t.userFollowsNoOne,
                  );
                }
                return SliverList.builder(
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    return AdaptiveContentWidth(
                      maxWidth: isBounded ? null : double.infinity,
                      padding: EdgeInsets.symmetric(
                        horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                          MediaQuery.sizeOf(context).width,
                          compactPadding: AppSpacing.screenPadding,
                        ),
                      ),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xs,
                        ),
                        leading: UserAvatar(url: user.avatarUrl, radius: 20),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                user.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.subheadlineEmphasized
                                    .copyWith(color: ext.textPrimary),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            UserTierBadge(
                              tier: user.subscriptionTier,
                              size: 16,
                            ),
                          ],
                        ),
                        subtitle: Text(
                          '@${user.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption1.copyWith(
                            color: ext.textSecondary,
                          ),
                        ),
                        trailing: AppIcon(
                          AppIcons.forward,
                          size: AppIconSize.inline,
                          color: ext.textTertiary,
                        ),
                        onTap: () => context.push(
                          RouteNames.userProfilePath(user.id),
                          extra: user,
                        ),
                      ),
                    );
                  },
                );
              },
              loading: () => const SliverFillRemaining(
                child: Center(child: AppleLoadingIndicator()),
              ),
              error: (err, _) => SliverFillRemaining(
                child: AppEmptyState.error(
                  title: t.errorSomethingWentWrong,
                  message: err.toString(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
