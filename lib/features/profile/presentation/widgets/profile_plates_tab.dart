import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../plates/presentation/providers/plate_providers.dart';
import '../../../plates/presentation/widgets/plate_feed_card.dart';
import 'profile_user_recipes_tab.dart' show profileUsesBoundedContentForWidth;

class ProfilePlatesTab extends ConsumerWidget {
  const ProfilePlatesTab({
    super.key,
    required this.userId,
    required this.isSelf,
  });

  final String userId;
  final bool isSelf;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final platesAsync = ref.watch(
      userPlatesProvider((userId: userId, includePrivate: isSelf)),
    );
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isDesktop = SleraBreakpoints.isDesktop(screenWidth);
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      screenWidth,
      compactPadding: AppSpacing.screenPadding,
    );
    final maxWidth = profileUsesBoundedContentForWidth(screenWidth)
        ? null
        : double.infinity;

    VoidCallback? buildOnDelete(String plateId) {
      if (!isSelf) return null;
      return () async {
        await ref.read(plateRepositoryProvider).deletePlate(plateId);
        if (context.mounted) {
          SleraToast.info(context, t.plateDeletedSuccess);
        }
      };
    }

    return platesAsync.when(
      loading: () => const Center(child: AppleLoadingIndicator()),
      error: (err, _) => Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.screenPadding),
          child: AppEmptyState.error(
            title: t.errorSomethingWentWrong,
            message: err.toString(),
          ),
        ),
      ),
      data: (plates) {
        return RefreshIndicator(
          color: AppColors.primary,
          displacement: 28,
          onRefresh: () async {
            ref.invalidate(
              userPlatesProvider((userId: userId, includePrivate: isSelf)),
            );
          },
          child: CustomScrollView(
            physics: const BouncingScrollPhysics(
              parent: AlwaysScrollableScrollPhysics(),
            ),
            slivers: [
              if (plates.isEmpty)
                AppEmptyState.empty(
                  useSliver: true,
                  iconPair: AppIcons.cook,
                  title: t.plateEmptySelfTitle,
                  message: isSelf
                      ? t.plateEmptySelfSubtitle
                      : t.plateEmptyOtherSubtitle,
                )
              else if (isDesktop)
                SliverLayoutBuilder(
                  builder: (context, constraints) {
                    final desktopSidePadding =
                        SleraBreakpoints.contentSidePaddingForWidth(
                          constraints.crossAxisExtent,
                          compactPadding: AppSpacing.screenPadding,
                        );
                    const columnCount = 3;
                    final rowCount = (plates.length / columnCount).ceil();
                    return SliverPadding(
                      padding: EdgeInsets.only(
                        top: AppSpacing.md,
                        bottom:
                            AppSpacing.xxl +
                            MediaQuery.paddingOf(context).bottom,
                      ),
                      sliver: SliverList.separated(
                        itemCount: rowCount,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: AppSpacing.md),
                        itemBuilder: (context, rowIndex) {
                          final start = rowIndex * columnCount;
                          return AdaptiveContentWidth(
                            maxWidth: SleraBreakpoints.profileMaxWidth,
                            padding: EdgeInsets.symmetric(
                              horizontal: desktopSidePadding,
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                for (var col = 0; col < columnCount; col++) ...[
                                  if (col > 0)
                                    const SizedBox(width: AppSpacing.md),
                                  Expanded(
                                    child: start + col < plates.length
                                        ? PlateFeedCard(
                                            plate: plates[start + col],
                                            compact: true,
                                            onDelete: buildOnDelete(
                                              plates[start + col].id,
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ],
                            ),
                          );
                        },
                      ),
                    );
                  },
                )
              else
                SliverPadding(
                  padding: EdgeInsets.symmetric(
                    horizontal: sidePadding,
                    vertical: AppSpacing.md,
                  ),
                  sliver: SliverList.separated(
                    itemCount: plates.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppSpacing.md),
                    itemBuilder: (context, index) {
                      final plate = plates[index];
                      return AdaptiveContentWidth(
                        maxWidth: maxWidth,
                        child: PlateFeedCard(
                          plate: plate,
                          onDelete: buildOnDelete(plate.id),
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
