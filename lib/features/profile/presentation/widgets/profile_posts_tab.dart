import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/tabs/slera_tabs.dart';
import 'profile_user_bites_tab.dart';
import 'profile_user_recipes_tab.dart';

class ProfilePostsTab extends ConsumerStatefulWidget {
  const ProfilePostsTab({super.key, required this.userId});
  final String userId;

  @override
  ConsumerState<ProfilePostsTab> createState() => _ProfilePostsTabState();
}

class _ProfilePostsTabState extends ConsumerState<ProfilePostsTab> {
  int _selectedSubTab = 0; // 0 = Recipes, 1 = Bites

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Column(
      children: [
        // Sub-navigation segment control
        AdaptiveContentWidth(
          maxWidth: profileUsesBoundedContentForWidth(
            MediaQuery.sizeOf(context).width,
          )
              ? null
              : double.infinity,
          padding: EdgeInsets.fromLTRB(
            SleraBreakpoints.contentSidePaddingForWidth(
              MediaQuery.sizeOf(context).width,
              compactPadding: AppSpacing.screenPadding,
            ),
            AppSpacing.md,
            SleraBreakpoints.contentSidePaddingForWidth(
              MediaQuery.sizeOf(context).width,
              compactPadding: AppSpacing.screenPadding,
            ),
            AppSpacing.xs,
          ),
          child: SleraSubTabBar<int>(
            selectedValue: _selectedSubTab,
            onChanged: (val) => setState(() => _selectedSubTab = val),
            items: [
              SleraSubTabItem(
                value: 0,
                label: t.recipes,
                icon: CupertinoIcons.book,
              ),
              SleraSubTabItem(
                value: 1,
                label: t.bites,
                icon: CupertinoIcons.play_rectangle,
              ),
            ],
          ),
        ),

        // Body content
        Expanded(
          child: IndexedStack(
            index: _selectedSubTab,
            children: [
              UserRecipeListTab(userId: widget.userId),
              UserBitesListTab(userId: widget.userId),
            ],
          ),
        ),
      ],
    );
  }
}
