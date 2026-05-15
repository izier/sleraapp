import 'dart:async';

import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/logger.dart';
import '../firebase_options.dart';
import 'app.dart';

Future<void> bootstrap() async {
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();

      FlutterError.onError = (details) {
        // Create a copy with a sanitized exception to prevent LegacyJavaScriptObject crash
        final sanitizedDetails = FlutterErrorDetails(
          exception: kIsWeb ? details.exception.toString() : details.exception,
          stack: details.stack,
          library: details.library,
          context: details.context,
        );
        
        FlutterError.presentError(sanitizedDetails);
        Logger.error(
          'Uncaught Flutter error',
          sanitizedDetails.exception,
          sanitizedDetails.stack,
        );
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        final sanitizedError = kIsWeb ? error.toString() : error;
        Logger.error('Uncaught platform error', sanitizedError, stack);
        return true;
      };

      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );

      // Initialize App Check for security.
      // Note: For web debug without a domain, we use the debug provider.
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode ? const AndroidDebugProvider() : const AndroidPlayIntegrityProvider(),
        providerApple: kDebugMode ? const AppleDebugProvider() : const AppleDeviceCheckProvider(),
        providerWeb: kDebugMode ? WebDebugProvider() : ReCaptchaV3Provider('6LeNzOUsAAAAAOCLrIybskpIaaB988xPaUqegXTq'),
      );

      runApp(const ProviderScope(child: BumbuApp()));
    },
        (error, stack) {
      Logger.error('Uncaught zone error', error, stack);
    },
  );
}
