import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../core/utils/logger.dart';
import '../features/recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import '../l10n/app_localizations.dart';
import '../features/pantry/presentation/providers/pantry_providers.dart';
import '../services/firebase/notification_service.dart';
import '../shared/providers/app_settings_provider.dart';
import '../services/sharing/shared_recipe_intent_provider.dart';
import '../features/cooking/presentation/widgets/cooking_pip_overlay.dart';
import 'router/app_router.dart';
import 'theme/app_theme_data.dart';
import 'theme/app_theme_extension.dart';

class BumbuApp extends ConsumerStatefulWidget {
  const BumbuApp({super.key});

  @override
  ConsumerState<BumbuApp> createState() => _BumbuAppState();
}

class _BumbuAppState extends ConsumerState<BumbuApp> {
  late final PantryExpiryNotificationScheduler _pantryExpiryScheduler;

  @override
  void initState() {
    super.initState();
    _pantryExpiryScheduler = PantryExpiryNotificationScheduler(
      checkExpiringItems: (lines) {
        return ref.read(notificationServiceProvider).checkExpiringItems(lines);
      },
    );
    unawaited(_initNotifications());
  }

  Future<void> _initNotifications() async {
    try {
      await ref.read(notificationServiceProvider).init();
    } catch (e, st) {
      Logger.error('Notification initialization failed', e, st);
    }
  }

  @override
  void dispose() {
    _pantryExpiryScheduler.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(pantryLinesProvider, (previous, next) {
      next.whenData((lines) {
        _pantryExpiryScheduler.schedule(lines);
      });
    });

    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appName,
      theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
      darkTheme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
      themeMode: ref.watch(themeModeProvider),
      routerConfig: router,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('id')],
      locale: ref.watch(localeProvider),
      builder: (context, child) {
        return Stack(
          children: [
            _SharedRecipeIntentListener(child: child ?? const SizedBox()),
            const CookingPipOverlay(),
          ],
        );
      },
    );
  }
}

class _SharedRecipeIntentListener extends ConsumerStatefulWidget {
  const _SharedRecipeIntentListener({required this.child});

  final Widget child;

  @override
  ConsumerState<_SharedRecipeIntentListener> createState() =>
      _SharedRecipeIntentListenerState();
}

class _SharedRecipeIntentListenerState
    extends ConsumerState<_SharedRecipeIntentListener> {
  var _isShowingImportSheet = false;

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(sharedRecipeIntentProvider, (previous, next) {
      final input = next?.trim();
      if (input == null || input.isEmpty || _isShowingImportSheet) return;

      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        _isShowingImportSheet = true;
        ref.read(sharedRecipeIntentProvider.notifier).consume();
        final targetContext = rootNavigatorKey.currentContext ?? context;
        await RecipeImportSheet.show(targetContext, initialInput: input);
        if (mounted) _isShowingImportSheet = false;
      });
    });

    return widget.child;
  }
}
