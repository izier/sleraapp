import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../core/utils/logger.dart';
import '../firebase_options.dart';
import '../services/remote_config_service.dart';
import 'app.dart';

Future<void> bootstrap() async {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (FlutterErrorDetails details) {
        // Keep original FlutterErrorDetails intact for Flutter Web inspector.
        FlutterError.dumpErrorToConsole(details);

        // Sanitize only for logging.
        final sanitizedException =
            kIsWeb ? details.exception.toString() : details.exception;

        Logger.error(
          'Uncaught Flutter error',
          sanitizedException,
          details.stack,
        );
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        final sanitizedError = kIsWeb ? error.toString() : error;

        Logger.error(
          'Uncaught platform error',
          sanitizedError,
          stack,
        );

        return true;
      };

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      final container = ProviderContainer();
      await container.read(remoteConfigServiceProvider).initialize();

      await Hive.initFlutter();
      await Hive.openBox('settings');

      // Initialize App Check for security in production/release/profile modes.
      if (!kDebugMode) {
        await FirebaseAppCheck.instance.activate(
          providerAndroid: const AndroidPlayIntegrityProvider(),
          providerApple: const AppleDeviceCheckProvider(),
          providerWeb: ReCaptchaV3Provider(
            '6LeNzOUsAAAAAOCLrIybskpIaaB988xPaUqegXTq',
          ),
        );
      }

      runApp(
        UncontrolledProviderScope(
          container: container,
          child: const BumbuApp(),
        ),
      );
    },
    (error, stack) {
      final sanitizedError = kIsWeb ? error.toString() : error;

      Logger.error(
        'Uncaught zone error',
        sanitizedError,
        stack,
      );
    },
  );
}
