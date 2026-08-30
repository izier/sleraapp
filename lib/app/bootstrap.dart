import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../core/utils/logger.dart';
import '../firebase_options.dart';
import '../l10n/app_localizations.dart';
import '../services/remote_config_service.dart';
import 'app.dart';
import 'config/app_config.dart';
import 'theme/app_theme_data.dart';
import 'theme/app_theme_extension.dart';
import 'theme/tokens/app_spacing.dart';
import 'theme/tokens/app_typography.dart';

Future<void> bootstrap() async {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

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

    _logError('Uncaught Flutter error', details.exception, details.stack);
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    _logError('Uncaught platform error', error, stack);
    return true;
  };
}

Future<ProviderContainer> _initializeServices() async {
  await AppConfig.initialize();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  // Enable offline Firestore cache persistence across all features
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );

  await FirebaseAppCheck.instance.activate(
    providerAndroid: kDebugMode
        ? const AndroidDebugProvider()
        : const AndroidPlayIntegrityProvider(),
    providerApple: kDebugMode
        ? const AppleDebugProvider()
        : const AppleAppAttestProvider(),
    providerWeb: kDebugMode
        ? WebDebugProvider(debugToken: 'E4A09CA9-042A-4A5C-8C65-F1333938392D')
        : ReCaptchaV3Provider('6LeNzOUsAAAAAOCLrIybskpIaaB988xPaUqegXTq'),
  );

  if (kDebugMode) {
    try {
      final token = await FirebaseAppCheck.instance.getToken();
      debugPrint('🔥 [AppCheck] Active Debug Token: $token');
    } catch (e, st) {
      Logger.error('🔥 [AppCheck] Could not retrieve App Check token', e, st);
    }
  }

  await Hive.initFlutter();
  await Hive.openBox('settings');

  if (!kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS)) {
    try {
      await MobileAds.instance.initialize();
    } catch (e, stack) {
      _logError('MobileAds initialization failed', e, stack);
    }
  }

  final container = ProviderContainer();
  await container.read(remoteConfigServiceProvider).initialize();

  return container;
}

void _logError(String message, Object error, StackTrace? stack) {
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
                      Icon(
                        Icons.error_outline,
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
