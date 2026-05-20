import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../app/theme/tokens/app_spacing.dart';
import '../../l10n/app_localizations.dart';
import 'layout/glass_container.dart';
import 'layout/app_empty_state.dart';

class FeaturePlaceholderPage extends StatelessWidget {
  const FeaturePlaceholderPage({
    super.key,
    required this.title,
    this.icon = CupertinoIcons.hammer_fill,
  });

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
            title: Text(title),
          ),
          SliverFillRemaining(
            hasScrollBody: false,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    theme.colorScheme.surface,
                    theme.colorScheme.primaryContainer.withValues(alpha: 0.2),
                    theme.colorScheme.surface,
                  ],
                ),
              ),
              child: GlassContainer(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.xxl),
                child: AppEmptyState(
                  isFullPage: true,
                  icon: icon,
                  title: t.featureComingSoon,
                  message:
                      'We are building something special for $title. Check back soon for the full experience!',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
