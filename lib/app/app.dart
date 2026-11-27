import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import '../core/feature_flags/app_features.dart';
import '../core/utils/logger.dart';
import '../features/recipe_parser/presentation/widgets/recipe_import_sheet.dart';
import '../l10n/app_localizations.dart';
import '../features/pantry/presentation/providers/pantry_providers.dart';
import '../services/ads/ad_service.dart';
import '../services/billing/in_app_billing_service.dart';
import '../services/feature_flags/feature_flag_service.dart';
import '../services/firebase/notification_service.dart';
import '../features/auth/presentation/providers/auth_provider.dart';
import '../shared/providers/app_settings_provider.dart';
import '../services/sharing/shared_recipe_intent_provider.dart';
import '../features/cooking/presentation/widgets/cooking_pip_overlay.dart';
import 'router/app_router.dart';
import 'theme/app_theme_data.dart';
import 'theme/app_theme_extension.dart';

import '../services/home_widget/kitchen_home_widget_service.dart';
import '../services/home_widget/kitchen_home_widget_sync_listener.dart';
import 'package:home_widget/home_widget.dart';

final ThemeData _resolvedLightTheme = appLightTheme.copyWith(
  extensions: [AppThemeExtension.light],
);
final ThemeData _resolvedDarkTheme = appDarkTheme.copyWith(
  extensions: [AppThemeExtension.dark],
);

class SleraApp extends ConsumerStatefulWidget {
  const SleraApp({super.key});

  @override
  ConsumerState<SleraApp> createState() => _SleraAppState();
}

class _SleraAppState extends ConsumerState<SleraApp> {
  late final PantryExpiryNotificationScheduler _pantryExpiryScheduler;
  StreamSubscription<Uri?>? _homeWidgetSubscription;

  @override
  void initState() {
    super.initState();
    _pantryExpiryScheduler = PantryExpiryNotificationScheduler(
      checkExpiringItems: (lines) {
        return ref.read(notificationServiceProvider).checkExpiringItems(lines);
      },
    );
    unawaited(_initNotifications());
    unawaited(_initHomeWidgetDeepLinks());
    unawaited(_initAds());
    unawaited(
      ref
          .read(inAppBillingServiceProvider)
          .syncAuthUser(ref.read(currentUserIdProvider)),
    );
  }

  Future<void> _initAds() async {
    try {
      if (!ref.read(isFeatureGloballyEnabledProvider(AppFeature.ads))) return;
      final adService = ref.read(adServiceProvider);
      if (!adService.isSupportedPlatform) return;
      await adService.initialize();
      if (mounted && ref.read(isFeatureEnabledProvider(AppFeature.ads))) {
        unawaited(adService.preloadRewardedAd());
      }
    } catch (e, st) {
      Logger.error('Ad initialization failed', e, st);
    }
  }

  Future<void> _initNotifications() async {
    try {
      await ref.read(notificationServiceProvider).init();
    } catch (e, st) {
      Logger.error('Notification initialization failed', e, st);
    }
  }

  Future<void> _initHomeWidgetDeepLinks() async {
    if (!KitchenHomeWidgetService.isSupported) return;
    try {
      await KitchenHomeWidgetService.initialize();
      final initialUri = await HomeWidget.initiallyLaunchedFromHomeWidget();
      if (initialUri != null) {
        _handleHomeWidgetUri(initialUri);
      }
      _homeWidgetSubscription = HomeWidget.widgetClicked.listen(
        _handleHomeWidgetUri,
      );
    } catch (e) {
      Logger.log('HomeWidget deep link init skipped on platform: $e');
    }
  }

  void _handleHomeWidgetUri(Uri? uri) {
    final route = KitchenHomeWidgetService.resolveRouteFromUri(uri);
    if (route != null) {
      try {
        navigateToAppLocation(ref.read(appRouterProvider), route);
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    _homeWidgetSubscription?.cancel();
    _pantryExpiryScheduler.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<String?>(currentUserIdProvider, (previous, next) {
      if (previous != next) {
        unawaited(ref.read(inAppBillingServiceProvider).syncAuthUser(next));
      }
    });

    ref.listen(pantryLinesProvider, (previous, next) {
      next.whenData((lines) {
        _pantryExpiryScheduler.schedule(lines);
      });
    });

    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appName,
      theme: _resolvedLightTheme,
      darkTheme: _resolvedDarkTheme,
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
        final mediaQuery = MediaQuery.of(context);
        final clampedScaler = mediaQuery.textScaler.clamp(
          minScaleFactor: 0.85,
          maxScaleFactor: 1.25,
        );
        return MediaQuery(
          data: mediaQuery.copyWith(textScaler: clampedScaler),
          child: Stack(
            children: [
              const _KitchenHomeWidgetSyncMount(),
              _SharedRecipeIntentListener(child: child ?? const SizedBox()),
              const CookingPipOverlay(),
            ],
          ),
        );
      },
    );
  }
}

class _KitchenHomeWidgetSyncMount extends ConsumerWidget {
  const _KitchenHomeWidgetSyncMount();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(kitchenHomeWidgetSyncProvider);
    return const SizedBox.shrink();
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
