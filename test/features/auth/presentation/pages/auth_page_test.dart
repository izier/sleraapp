import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/router/route_names.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/pages/auth_page.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/providers/app_settings_provider.dart';
import 'package:slera/shared/widgets/navigation/slera_back_button.dart';

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _FakeAuthNotifier() : super(const AsyncData(null));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSignInNotifier extends StateNotifier<AsyncValue<void>>
    implements SignInNotifier {
  _FakeSignInNotifier() : super(const AsyncData(null));

  @override
  void clearError() {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockAppSettingsNotifier extends AppSettingsNotifier {
  _MockAppSettingsNotifier([this._locale = const Locale('en')]);

  final Locale _locale;

  @override
  AppSettingsState build() {
    return AppSettingsState(
      themeMode: ThemeMode.light,
      locale: _locale,
      voiceGuideEnabled: true,
      voiceAutoReadNextStep: true,
      voiceConfirmActions: true,
      voiceTimerAnnouncements: true,
      voiceLanguageCode: _locale.languageCode,
      voiceSpeechRate: 1.0,
      notifyRecommendations: true,
      notifyPantryExpiry: true,
      notifySocial: true,
      notifyCookingTimers: true,
    );
  }
}

Widget _buildAuthRouterApp({
  required Locale locale,
  required ThemeData theme,
  String initialLocation = RouteNames.auth,
}) {
  final router = GoRouter(
    initialLocation: initialLocation,
    routes: [
      GoRoute(
        path: RouteNames.landing,
        builder: (_, _) => const Scaffold(body: Text('Landing Screen')),
      ),
      GoRoute(
        path: RouteNames.auth,
        builder: (_, _) => const AuthPage(),
      ),
    ],
  );

  return ProviderScope(
    overrides: [
      appSettingsProvider.overrideWith(() => _MockAppSettingsNotifier(locale)),
      authStateProvider.overrideWith((_) => _FakeAuthNotifier()),
      signInStateProvider.overrideWith((_) => _FakeSignInNotifier()),
    ],
    child: MaterialApp.router(
      theme: theme,
      locale: locale,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      routerConfig: router,
    ),
  );
}

void main() {
  testWidgets(
    'AuthPage always renders SleraBackButton and returns to /landing when !canPop',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _buildAuthRouterApp(
          locale: const Locale('en'),
          theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SleraBackButton), findsOneWidget);
      await tester.tap(find.byType(SleraBackButton));
      await tester.pumpAndSettle();

      expect(find.text('Landing Screen'), findsOneWidget);
    },
  );

  testWidgets(
    'AuthPage displays clickable Terms and Privacy links in Login mode and opens sheets',
    (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        _buildAuthRouterApp(
          locale: const Locale('en'),
          theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Terms of Service'), findsOneWidget);
      expect(find.text('Privacy Policy'), findsOneWidget);

      await tester.tap(find.text('Privacy Policy'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Privacy Policy for Slera'), findsOneWidget);
    },
  );

  for (final vp in const [
    (size: Size(1440, 900), label: '1440x900', scale: 1.0),
    (size: Size(390, 844), label: '390x844', scale: 1.0),
    (size: Size(320, 568), label: '320x568', scale: 1.3),
  ]) {
    testWidgets(
      'AuthPage Sign Up mode renders without overflow at ${vp.label} (${vp.scale}x)',
      (tester) async {
        tester.view.physicalSize = vp.size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MediaQuery(
            data: MediaQueryData(
              size: vp.size,
              textScaler: TextScaler.linear(vp.scale),
            ),
            child: _buildAuthRouterApp(
              locale: const Locale('id'),
              theme: appDarkTheme.copyWith(
                extensions: [AppThemeExtension.dark],
              ),
              initialLocation: '${RouteNames.auth}?mode=register',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Ketentuan Layanan'), findsOneWidget);
        expect(find.text('Kebijakan Privasi'), findsOneWidget);
      },
    );
  }
}
