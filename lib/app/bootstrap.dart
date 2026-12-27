import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../core/firestore/firestore_permission_logger.dart';
import '../core/utils/logger.dart';
import '../firebase_options.dart';
import '../l10n/app_localizations.dart';
import '../services/remote_config_service.dart';
import 'app.dart';
import 'config/app_config.dart';
import 'url_strategy.dart';
import 'theme/app_theme_data.dart';
import 'theme/app_theme_extension.dart';
import 'theme/tokens/app_colors.dart';
import 'theme/tokens/app_icons.dart';
import 'theme/tokens/app_spacing.dart';
import 'theme/tokens/app_typography.dart';

const String _kWebAppCheckDebugToken = String.fromEnvironment(
  'SLERA_WEB_APP_CHECK_DEBUG_TOKEN',
);

base class _FirestoreProviderPermissionObserver extends ProviderObserver {
  const _FirestoreProviderPermissionObserver();

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) {
    if (FirestorePermissionLogger.isPermissionDenied(error)) {
      final name = context.provider.name ?? context.provider.runtimeType.toString();
      FirestorePermissionLogger.logIfPermissionDenied(
        feature: name,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }
}

Future<void> bootstrap() async {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      configureAppUrlStrategy();
      GoRouter.optionURLReflectsImperativeAPIs = true;
      PaintingBinding.instance.imageCache.maximumSize = 150;
      PaintingBinding.instance.imageCache.maximumSizeBytes = 80 << 20;

      _registerGlobalErrorHandlers();

      try {
        final container = await _initializeServices();

        runApp(
          UncontrolledProviderScope(
            container: container,
            child: const SleraApp(),
          ),
        );
      } catch (error, stack) {
        _logError('Startup initialization failed', error, stack);
        runApp(const _BootstrapErrorApp());
      }
    },
    (error, stack) {
      _logError('Uncaught zone error', error, stack);
    },
  );
}

void _registerGlobalErrorHandlers() {
  FlutterError.onError = (FlutterErrorDetails details) {
    // Keep original FlutterErrorDetails intact for Flutter Web inspector.
    FlutterError.dumpErrorToConsole(details);

    FirestorePermissionLogger.logIfPermissionDenied(
      feature: 'FlutterFramework',
      error: details.exception,
      stackTrace: details.stack,
    );
    if (!kIsWeb && !kDebugMode && Firebase.apps.isNotEmpty) {
      try {
        unawaited(FirebaseCrashlytics.instance.recordFlutterFatalError(details));
      } catch (_) {}
    }
    _logError('Uncaught Flutter error', details.exception, details.stack, recordCrashlytics: false);
  };

  ErrorWidget.builder = (FlutterErrorDetails details) {
    if (kDebugMode) {
      return ErrorWidget(details.exception);
    }
    return Material(
      type: MaterialType.transparency,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AppIcon(
                AppIcons.error,
                size: 28,
                color: AppColors.aiProcessing,
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                lookupAppLocalizations(PlatformDispatcher.instance.locale).errorDisplayingSection,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 12, color: AppColors.aiProcessing),
              ),
            ],
          ),
        ),
      ),
    );
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    FirestorePermissionLogger.logIfPermissionDenied(
      feature: 'AsyncPlatform',
      error: error,
      stackTrace: stack,
    );
    _logError('Uncaught platform error', error, stack);
    return true;
  };
}

Future<ProviderContainer> _initializeServices() async {
  // 1. Parallelize core platform & persistence initialization
  await Future.wait([
    AppConfig.initialize(),
    Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform),
    kIsWeb ? _initHiveWebSafely() : Hive.initFlutter(),
  ]);

  if (!kIsWeb) {
    // Enable offline Firestore cache persistence on native platforms with a
    // bounded 100 MB limit. Firebase JS SDK already defaults to fast
    // in-memory cache on Web without IndexedDB contention.
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: 104857600, // 100 MB
    );
  }

  Future<void> activateAppCheck() {
    return FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestProvider(),
      providerWeb: kDebugMode
          ? (_kWebAppCheckDebugToken.isNotEmpty
                ? WebDebugProvider(debugToken: _kWebAppCheckDebugToken)
                : WebDebugProvider())
          : ReCaptchaV3Provider('6LewIIktAAAAAG5Pf11LO6MxXaSMR232qXGhWgOz'),
    );
  }

  final container = ProviderContainer(
    observers: const [_FirestoreProviderPermissionObserver()],
  );

  if (kIsWeb) {
    await _openSettingsBoxSafely();
    // Defer heavy Web initialization (ReCaptchaV3 AppCheck, affinity Hive box,
    // and Remote Config fetch) so first frame paints without network blocking.
    unawaited(_openAffinityBoxSafely());
    unawaited(_activateAppCheckSafely(activateAppCheck));
    unawaited(container.read(remoteConfigServiceProvider).initialize());
    return container;
  }

  // 2. Parallelize AppCheck activation and Hive box opening on native platforms
  await Future.wait([
    Hive.openBox('settings'),
    Hive.openBox('slera_feed_affinity'),
    activateAppCheck(),
  ]);

  try {
    await FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled(
      !kDebugMode,
    );
  } catch (_) {
    // Desktop and test bindings may not implement Crashlytics channel.
  }
  await container.read(remoteConfigServiceProvider).initialize();

  return container;
}

Future<void> _initHiveWebSafely() async {
  try {
    await Hive.initFlutter();
  } catch (error, stack) {
    _logError('Web Hive initialization failed', error, stack);
  }
}

Future<void> _openSettingsBoxSafely() async {
  try {
    await Hive.openBox('settings');
  } catch (error, stack) {
    _logError('Web settings box open failed', error, stack);
  }
}

Future<void> _openAffinityBoxSafely() async {
  try {
    await Hive.openBox('slera_feed_affinity');
  } catch (error, stack) {
    _logError('Deferred affinity box open failed', error, stack);
  }
}

Future<void> _activateAppCheckSafely(Future<void> Function() activate) async {
  try {
    await activate();
  } catch (error, stack) {
    _logError('Deferred AppCheck activation failed', error, stack);
  }
}

void _logError(
  String message,
  Object error,
  StackTrace? stack, {
  bool recordCrashlytics = true,
}) {
  FirestorePermissionLogger.logIfPermissionDenied(
    feature: message,
    error: error,
    stackTrace: stack,
  );
  if (recordCrashlytics && !kIsWeb && !kDebugMode && Firebase.apps.isNotEmpty) {
    try {
      unawaited(
        FirebaseCrashlytics.instance.recordError(
          error,
          stack,
          reason: message,
          fatal: false,
        ),
      );
    } catch (_) {}
  }
  final sanitizedError = kIsWeb ? error.toString() : error;
  Logger.error(message, sanitizedError, stack);
}

class _BootstrapErrorApp extends StatelessWidget {
  const _BootstrapErrorApp();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
      darkTheme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [Locale('en'), Locale('id')],
      home: Builder(
        builder: (context) {
          final l10n = AppLocalizations.of(context)!;
          final theme = Theme.of(context);

          return Scaffold(
            body: SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppSpacing.screenPadding),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AppIcon(
                        AppIcons.error,
                        color: theme.colorScheme.error,
                        size: AppSpacing.xxxl,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        l10n.errorSomethingWentWrong,
                        style: AppTypography.title3Emphasized.copyWith(
                          color: theme.colorScheme.onSurface,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        l10n.errorUnknown,
                        style: AppTypography.subheadline.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
