import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/router/app_router.dart';
import 'package:slera/app/router/route_names.dart';
import 'package:slera/app/theme/app_theme_data.dart';
import 'package:slera/app/theme/app_theme_extension.dart';
import 'package:slera/app/url_strategy.dart';
import 'package:slera/features/profile/presentation/pages/privacy_policy_page.dart';
import 'package:slera/features/profile/presentation/pages/terms_of_service_page.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/navigation/slera_back_button.dart';

void main() {
  group('Legal SPA routing & legacy hash normalization', () {
    test('normalizeLegacyHashRoute normalizes #/... deep-links and ignores non-route hashes', () {
      expect(normalizeLegacyHashRoute(hash: '#/privacy'), '/privacy');
      expect(normalizeLegacyHashRoute(hash: '#/terms'), '/terms');
      expect(
        normalizeLegacyHashRoute(hash: '#/privacy', search: '?lang=id'),
        '/privacy?lang=id',
      );
      expect(
        normalizeLegacyHashRoute(hash: '#/recipe/123?tab=steps', search: '?ignored=1'),
        '/recipe/123?tab=steps',
      );
      expect(normalizeLegacyHashRoute(hash: '#/'), '/');
      expect(normalizeLegacyHashRoute(hash: ''), isNull);
      expect(normalizeLegacyHashRoute(hash: '#section'), isNull);
    });

    test('appRedirectLocation allows /privacy and /terms unconditionally (including trailing slashes)', () {
      for (final route in const [
        RouteNames.privacy,
        '${RouteNames.privacy}/',
        RouteNames.terms,
        '${RouteNames.terms}/',
      ]) {
        // Unauthenticated visitor
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: false,
            emailVerified: false,
            hasUsername: false,
            location: route,
            personalizationKnown: false,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          isNull,
        );

        // Guest mode visitor
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: false,
            emailVerified: false,
            hasUsername: false,
            location: route,
            personalizationKnown: true,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
            isGuestMode: true,
          ),
          isNull,
        );

        // Signed-in user missing username, unverified email, incomplete onboarding
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: false,
            hasUsername: false,
            location: route,
            personalizationKnown: true,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          isNull,
        );

        // Signed-in user with username but unverified email
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: false,
            hasUsername: true,
            location: route,
            personalizationKnown: true,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          isNull,
        );

        expect(isGuestAllowedRoute(route), isTrue);
      }
    });

    testWidgets('GoRouter renders PrivacyPolicyPage for trailing-slash /privacy/', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: '/privacy/',
        routes: [
          GoRoute(
            path: RouteNames.landing,
            builder: (_, _) => const Scaffold(body: Text('Landing Target')),
          ),
          GoRoute(
            path: RouteNames.privacy,
            builder: (_, _) => const PrivacyPolicyPage(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PrivacyPolicyPage), findsOneWidget);
      expect(find.textContaining('Privacy Policy for Slera'), findsOneWidget);
    });

    testWidgets('PrivacyPolicyPage falls back to /landing when !canPop', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: RouteNames.privacy,
        routes: [
          GoRoute(
            path: RouteNames.landing,
            builder: (_, _) => const Scaffold(body: Text('Landing Target')),
          ),
          GoRoute(
            path: RouteNames.privacy,
            builder: (_, _) => const PrivacyPolicyPage(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: appLightTheme.copyWith(extensions: [AppThemeExtension.light]),
            locale: const Locale('en'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(PrivacyPolicyPage), findsOneWidget);
      expect(find.textContaining('Privacy Policy for Slera'), findsOneWidget);

      await tester.tap(find.byType(SleraBackButton));
      await tester.pumpAndSettle();

      expect(find.text('Landing Target'), findsOneWidget);
    });

    testWidgets('TermsOfServicePage falls back to /landing when !canPop', (
      tester,
    ) async {
      final router = GoRouter(
        initialLocation: RouteNames.terms,
        routes: [
          GoRoute(
            path: RouteNames.landing,
            builder: (_, _) => const Scaffold(body: Text('Landing Target')),
          ),
          GoRoute(
            path: RouteNames.terms,
            builder: (_, _) => const TermsOfServicePage(),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp.router(
            theme: appDarkTheme.copyWith(extensions: [AppThemeExtension.dark]),
            locale: const Locale('id'),
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TermsOfServicePage), findsOneWidget);
      expect(find.textContaining('Ketentuan Layanan Slera'), findsOneWidget);

      await tester.tap(find.byType(SleraBackButton));
      await tester.pumpAndSettle();

      expect(find.text('Landing Target'), findsOneWidget);
    });
  });
}
