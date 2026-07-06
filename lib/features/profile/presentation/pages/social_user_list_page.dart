import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/badges/user_tier_badge.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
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
    final theme = Theme.of(context);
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
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
            title: Text(title),
          ),
          SliverPadding(
            padding: EdgeInsets.only(
              bottom: AppSpacing.huge + MediaQuery.of(context).padding.bottom,
            ),
            sliver: usersAsync.when(
              data: (users) {
                if (users.isEmpty) {
                  return SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: AppEmptyState(
                        icon: type == SocialListType.followers
                            ? CupertinoIcons.person_2
                            : CupertinoIcons.person_add,
                        title: type == SocialListType.followers
                            ? t.noFollowersYet
                            : t.noFollowingYet,
                        message: type == SocialListType.followers
                            ? t.userHasNoFollowers
                            : t.userFollowsNoOne,
                      ),
                    ),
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
                            Expanded(
                              child: Text(
                                user.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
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
                        ),
                        trailing: const Icon(
                          CupertinoIcons.chevron_forward,
                          size: 16,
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
