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
    final sidePadding = SleraBreakpoints.contentSidePaddingForWidth(
      screenWidth,
      compactPadding: AppSpacing.screenPadding,
    );
    final maxWidth = profileUsesBoundedContentForWidth(screenWidth)
        ? null
        : double.infinity;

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
        return RefreshIndicator.adaptive(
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
                          onDelete: isSelf
                              ? () async {
                                  await ref
                                      .read(plateRepositoryProvider)
                                      .deletePlate(plate.id);
                                  if (context.mounted) {
                                    SleraToast.info(
                                      context,
                                      t.plateDeletedSuccess,
                                    );
                                  }
                                }
                              : null,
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
