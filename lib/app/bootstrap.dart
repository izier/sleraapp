import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../core/firestore/firestore_permission_logger.dart';
import '../core/utils/logger.dart';
import '../firebase_options.dart';
import '../l10n/app_localizations.dart';
import '../services/remote_config_service.dart';
import 'app.dart';
import 'config/app_config.dart';
import 'theme/app_theme_data.dart';
import 'theme/app_theme_extension.dart';
import 'theme/tokens/app_colors.dart';
import 'theme/tokens/app_icons.dart';
import 'theme/tokens/app_spacing.dart';
import 'theme/tokens/app_typography.dart';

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
    _logError('Uncaught Flutter error', details.exception, details.stack);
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
    Hive.initFlutter(),
  ]);

  // Enable offline Firestore cache persistence with a bounded 100 MB limit (enables automatic LRU disk GC)
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: 104857600, // 100 MB
  );

  // 2. Parallelize AppCheck activation and Hive settings box opening
  await Future.wait([
    Hive.openBox('settings'),
    FirebaseAppCheck.instance.activate(
      providerAndroid: kDebugMode
          ? const AndroidDebugProvider()
          : const AndroidPlayIntegrityProvider(),
      providerApple: kDebugMode
          ? const AppleDebugProvider()
          : const AppleAppAttestProvider(),
      providerWeb: kDebugMode
          ? WebDebugProvider(debugToken: 'E4A09CA9-042A-4A5C-8C65-F1333938392D')
          : ReCaptchaV3Provider('6LeNzOUsAAAAAOCLrIybskpIaaB988xPaUqegXTq'),
    ),
  ]);

  final container = ProviderContainer(
    observers: const [_FirestoreProviderPermissionObserver()],
  );
  await container.read(remoteConfigServiceProvider).initialize();

  return container;
}

void _logError(String message, Object error, StackTrace? stack) {
  FirestorePermissionLogger.logIfPermissionDenied(
    feature: message,
    error: error,
    stackTrace: stack,
  );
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
