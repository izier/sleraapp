import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../social/presentation/providers/video_post_provider.dart';
import '../../../social/presentation/widgets/bite_card.dart';
import 'profile_user_recipes_tab.dart' show profileUsesBoundedContentForWidth;

class UserBitesListTab extends ConsumerStatefulWidget {
  const UserBitesListTab({super.key, required this.userId});
  final String userId;

  @override
  ConsumerState<UserBitesListTab> createState() => _UserBitesListTabState();
}

class _UserBitesListTabState extends ConsumerState<UserBitesListTab> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bitesAsync = ref.watch(userBitesProvider(widget.userId));
    final t = AppLocalizations.of(context)!;
    final currentUser = ref.watch(authStateProvider).value;
    final isMe = currentUser?.id == widget.userId;

    return bitesAsync.when(
      data: (bites) {
        final filtered = bites.where((b) {
          final q = _query.toLowerCase();
          return b.title.toLowerCase().contains(q) ||
              b.caption.toLowerCase().contains(q) ||
              b.category.toLowerCase().contains(q) ||
              (b.recipeTitle?.toLowerCase().contains(q) ?? false);
        }).toList();

        return RefreshIndicator.adaptive(
          onRefresh: () async => ref.refresh(userBitesProvider(widget.userId)),
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              // Search Bar (Always accessible when there are bites or active search)
              if (bites.isNotEmpty || _query.isNotEmpty)
                SliverToBoxAdapter(
                  child: AdaptiveContentWidth(
                    maxWidth:
                        profileUsesBoundedContentForWidth(
                          MediaQuery.sizeOf(context).width,
                        )
                        ? null
                        : double.infinity,
                    padding: EdgeInsets.fromLTRB(
                      SleraBreakpoints.contentSidePaddingForWidth(
                        MediaQuery.sizeOf(context).width,
                        compactPadding: AppSpacing.screenPadding,
                      ),
                      AppSpacing.sm,
                      SleraBreakpoints.contentSidePaddingForWidth(
                        MediaQuery.sizeOf(context).width,
                        compactPadding: AppSpacing.screenPadding,
                      ),
                      AppSpacing.sm,
                    ),
                    child: AppSearchBar(
                      controller: _searchController,
                      hintText: t.searchBites,
                      onChanged: (v) => setState(() => _query = v),
                    ),
                  ),
                ),

              if (filtered.isEmpty && _query.isNotEmpty)
                AppEmptyState.searchEmpty(
                  useSliver: true,
                  query: _query,
                  title: t.noBitesFound,
                  message: t.noBitesFoundQuery(_query),
                  onClear: () {
                    _searchController.clear();
                    setState(() => _query = '');
                  },
                )
              else if (bites.isEmpty)
                AppEmptyState.empty(
                  useSliver: true,
                  iconPair: AppIcons.video,
                  title: t.noBitesYet,
                  message: isMe ? t.noBitesYetMe : t.noBitesYetCreator,
                  action:
                      isMe &&
                          ref.watch(
                            isFeatureGloballyEnabledProvider(
                              AppFeature.bitesUpload,
                            ),
                          )
                      ? SleraButton.outlined(
                          onPressed: () => context.push(RouteNames.bitesUpload),
                          icon: const AppIcon(
                            AppIcons.addCircle,
                            size: AppIconSize.inline,
                          ),
                          label: t.uploadBite,
                        )
                      : null,
                )
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(
                    SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                    AppSpacing.xs,
                    SleraBreakpoints.contentSidePaddingForWidth(
                      MediaQuery.sizeOf(context).width,
                      compactPadding: AppSpacing.screenPadding,
                    ),
                    AppSpacing.xl,
                  ),
                  sliver: SliverGrid(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 200,
                          mainAxisSpacing: AppSpacing.md,
                          crossAxisSpacing: AppSpacing.md,
                          childAspectRatio: 0.68,
                        ),
                    delegate: SliverChildBuilderDelegate((context, index) {
                      final bite = filtered[index];
                      return BiteCard(
                        bite: bite,
                        showModerationStatus: isMe,
                        onTap: () {
                          context.push(
                            RouteNames.videoFeed,
                            extra: {
                              'biteId': bite.id,
                              'creatorId': widget.userId,
                            },
                          );
                        },
                      );
                    }, childCount: filtered.length),
                  ),
                ),
            ],
          ),
        );
      },
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (e, _) => Center(
        child: AppEmptyState.error(
          title: t.errorSomethingWentWrong,
          message: e.toString(),
        ),
      ),
    );
  }
}
