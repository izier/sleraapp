import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../shell/widgets/floating_nav_bar.dart';
import '../../../features/recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import '../../../features/recipe_parser/presentation/providers/recipe_parser_provider.dart';
import '../../../shared/providers/shared_intent_provider.dart';
import '../../../services/firebase/notification_service.dart';
import '../../../features/activity/presentation/providers/notification_provider.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  void _showImportSheet(BuildContext context, WidgetRef ref, String url) {
    if (ref.read(isImportSheetVisibleProvider)) return;

    ref.read(isImportSheetVisibleProvider.notifier).state = true;
    RecipeImportSheet.show(context, initialInput: url).then((_) {
      ref.read(isImportSheetVisibleProvider.notifier).state = false;
    });
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final notificationCount = ref.watch(notificationCountProvider);
    final chatCount = ref.watch(unreadChatsCountProvider);

    // Listen for shared links
    ref.listen(sharedIntentProvider, (previous, next) {
      final url = next.value;
      if (url != null && url.isNotEmpty) {
        _showImportSheet(context, ref, url);
      }
    });

    // Listen for initial shared link (app cold start)
    ref.listen(initialSharedIntentProvider, (previous, next) {
      final url = next.value;
      if (url != null && url.isNotEmpty) {
        _showImportSheet(context, ref, url);
      }
    });

    return Scaffold(
      extendBody: true,
      resizeToAvoidBottomInset: false,
      body: navigationShell,
      bottomNavigationBar: FloatingNavBar(
        currentIndex: navigationShell.currentIndex,
        onTap: _onTap,
        items: [
          BottomNavigationBarItem(
            icon: const Icon(CupertinoIcons.house),
            activeIcon: const Icon(CupertinoIcons.house_fill),
            label: t.home,
          ),
          BottomNavigationBarItem(
            icon: const Icon(CupertinoIcons.archivebox),
            activeIcon: const Icon(CupertinoIcons.archivebox_fill),
            label: t.kitchen,
          ),
          BottomNavigationBarItem(
            icon: Badge.count(
              count: notificationCount,
              isLabelVisible: notificationCount > 0,
              child: const Icon(CupertinoIcons.rectangle_stack),
            ),
            activeIcon: Badge.count(
              count: notificationCount,
              isLabelVisible: notificationCount > 0,
              child: const Icon(CupertinoIcons.rectangle_stack_fill),
            ),
            label: t.activity,
          ),
          BottomNavigationBarItem(
            icon: Badge.count(
              count: chatCount,
              isLabelVisible: chatCount > 0,
              child: const Icon(CupertinoIcons.chat_bubble),
            ),
            activeIcon: Badge.count(
              count: chatCount,
              isLabelVisible: chatCount > 0,
              child: const Icon(CupertinoIcons.chat_bubble_fill),
            ),
            label: t.chat,
          ),
          BottomNavigationBarItem(
            icon: const Icon(CupertinoIcons.person),
            activeIcon: const Icon(CupertinoIcons.person_fill),
            label: t.profile,
          ),
        ],
      ),
    );
  }
}
