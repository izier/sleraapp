import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../features/personalization/presentation/providers/personalization_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../router/route_names.dart';
import '../../shell/widgets/floating_nav_bar.dart';
import '../../../features/recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import '../../../shared/providers/shared_intent_provider.dart';

class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  void _onTap(int index) {
    navigationShell.goBranch(
      index,
      initialLocation: index == navigationShell.currentIndex,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final personalization = ref.watch(personalizationProvider);
    final dismissedUserId = ref.watch(personalizationDismissedUserProvider);

    // Listen for shared links
    ref.listen(sharedIntentProvider, (previous, next) {
      final url = next.value;
      if (url != null && url.isNotEmpty) {
        RecipeImportSheet.show(context, initialInput: url);
      }
    });

    // Listen for initial shared link (app cold start)
    ref.listen(initialSharedIntentProvider, (previous, next) {
      final url = next.value;
      if (url != null && url.isNotEmpty) {
        RecipeImportSheet.show(context, initialInput: url);
      }
    });

    personalization.whenData((data) {
      final userId = ref.read(authStateProvider).value?.id;
      if (!data.needsOnboarding || dismissedUserId == userId) return;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted) context.go(RouteNames.personalization);
      });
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
            icon: const Icon(CupertinoIcons.rectangle_stack),
            activeIcon: const Icon(CupertinoIcons.rectangle_stack_fill),
            label: t.activity,
          ),
          BottomNavigationBarItem(
            icon: const Icon(CupertinoIcons.chat_bubble),
            activeIcon: const Icon(CupertinoIcons.chat_bubble_fill),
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
