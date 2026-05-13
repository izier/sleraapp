import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../../../app/shell/widgets/floating_nav_bar.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';

class ActivityPage extends StatelessWidget {
  const ActivityPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    // Mock activities
    final activities = [
      _ActivityItem(
        user: 'Sarah Chen',
        action: 'liked your recipe',
        target: 'Spicy Miso Ramen',
        time: '2m ago',
        icon: CupertinoIcons.heart_fill,
        iconColor: Colors.red,
      ),
      _ActivityItem(
        user: 'Marcus Wright',
        action: 'started following you',
        time: '1h ago',
        icon: CupertinoIcons.person_add_solid,
        iconColor: Colors.blue,
      ),
      _ActivityItem(
        user: 'Elena Rodriguez',
        action: 'commented on',
        target: 'Summer Berry Tart',
        time: '3h ago',
        icon: CupertinoIcons.chat_bubble_fill,
        iconColor: Colors.green,
      ),
    ];

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.large(
            title: Text(t.activity),
            backgroundColor: theme.scaffoldBackgroundColor,
            surfaceTintColor: theme.colorScheme.surface,
            scrolledUnderElevation: 3.0,
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.lg,
              AppSpacing.lg,
              FloatingNavBar.totalHeight(context),
            ),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                final item = activities[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.lg),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Stack(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor:
                                theme.colorScheme.surfaceContainerHighest,
                            child: Text(item.user[0]),
                          ),
                          Positioned(
                            right: 0,
                            bottom: 0,
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: BoxDecoration(
                                color: theme.scaffoldBackgroundColor,
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                item.icon,
                                size: 12,
                                color: item.iconColor,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(width: AppSpacing.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            RichText(
                              text: TextSpan(
                                style: theme.textTheme.bodyMedium,
                                children: [
                                  TextSpan(
                                    text: item.user,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const TextSpan(text: ' '),
                                  TextSpan(text: item.action),
                                  if (item.target != null) ...[
                                    const TextSpan(text: ' '),
                                    TextSpan(
                                      text: item.target,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                            const SizedBox(height: AppSpacing.xs),
                            Text(
                              item.time,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }, childCount: activities.length),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActivityItem {
  _ActivityItem({
    required this.user,
    required this.action,
    this.target,
    required this.time,
    required this.icon,
    required this.iconColor,
  });
  final String user;
  final String action;
  final String? target;
  final String time;
  final IconData icon;
  final Color iconColor;
}
