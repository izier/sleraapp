import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/app/router/app_router.dart';
import 'package:slera/app/router/route_names.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/features/auth/presentation/pages/auth_page.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/recipe/domain/entities/recipe.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/providers/app_settings_provider.dart';

class _FakeAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  _FakeAuthNotifier() : super(const AsyncData(null));

  void emitUser(AppUser? user) {
    state = AsyncData(user);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _FakeSignInNotifier extends StateNotifier<AsyncValue<void>>
    implements SignInNotifier {
  _FakeSignInNotifier() : super(const AsyncData(null));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  group('route extra helpers', () {
    test('recipeRouteExtra only accepts Recipe extras', () {
      final recipe = _recipe('recipe-1');

      expect(recipeRouteExtra(recipe), same(recipe));
      expect(recipeRouteExtra(null), isNull);
      expect(recipeRouteExtra({'id': 'recipe-1'}), isNull);
    });

    test('mapRouteExtra safely normalizes dynamic map extras', () {
      expect(mapRouteExtra(null), isEmpty);
      expect(mapRouteExtra('bad'), isEmpty);
      expect(
        mapRouteExtra({'roomId': 42, 'targetMessageId': 'm1'}),
        containsPair('roomId', 42),
      );
      expect(mapRouteExtra({1: 'one', null: 'skip'}), equals({'1': 'one'}));
    });
  });

  group('appRedirectLocation', () {
    test(
      'keeps signed-in users on splash while personalization is unknown',
      () {
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: true,
            location: RouteNames.splash,
            personalizationKnown: false,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          isNull,
        );
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: true,
            location: RouteNames.auth,
            personalizationKnown: false,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          RouteNames.splash,
        );
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: true,
            location: RouteNames.onboarding,
            personalizationKnown: false,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          RouteNames.splash,
        );
      },
    );

    test('collapses dismissed personalization into completed gate state', () {
      expect(
        personalizationGateState(
          personalizationKnown: true,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: true,
        ),
        PersonalizationGateState.completed,
      );
    });

    test('keeps unverified users on verify email and off onboarding', () {
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: false,
          hasUsername: true,
          location: RouteNames.onboarding,
          personalizationKnown: true,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        RouteNames.verifyEmail,
      );
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: false,
          hasUsername: true,
          location: RouteNames.verifyEmail,
          personalizationKnown: true,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        isNull,
      );
    });

    test('sends verified users from verify email to onboarding or home', () {
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: true,
          hasUsername: true,
          location: RouteNames.verifyEmail,
          personalizationKnown: true,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        RouteNames.onboarding,
      );
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: true,
          hasUsername: true,
          location: RouteNames.verifyEmail,
          personalizationKnown: true,
          personalizationComplete: true,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        RouteNames.home,
      );
    });

    test(
      'does not redirect already onboarded user to home if coming from settings',
      () {
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: true,
            location: RouteNames.personalization,
            personalizationKnown: true,
            personalizationComplete: true,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
            isFromSettings: true,
          ),
          isNull,
        );
      },
    );

    test('falls back to landing for guests leaving guest routes', () {
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: false,
          emailVerified: false,
          hasUsername: false,
          location: RouteNames.home,
          personalizationKnown: false,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
        ),
        RouteNames.landing,
      );
    });

    test('allows browse routes and redirects landing to home in guest mode', () {
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: false,
          emailVerified: false,
          hasUsername: false,
          location: RouteNames.landing,
          personalizationKnown: true,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
          isGuestMode: true,
        ),
        RouteNames.home,
      );
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: false,
          emailVerified: false,
          hasUsername: false,
          location: RouteNames.home,
          personalizationKnown: true,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
          isGuestMode: true,
        ),
        isNull,
      );
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: false,
          emailVerified: false,
          hasUsername: false,
          location: RouteNames.recipeDetailPath('recipe-1'),
          personalizationKnown: true,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
          isGuestMode: true,
        ),
        isNull,
      );
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: false,
          emailVerified: false,
          hasUsername: false,
          location: RouteNames.profileMenu,
          personalizationKnown: true,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
          isGuestMode: true,
        ),
        RouteNames.auth,
      );
    });

    test(
      'routes signed-in users without usernames to username setup first',
      () {
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: false,
            location: RouteNames.home,
            personalizationKnown: true,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          RouteNames.usernameSetup,
        );
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: false,
            location: RouteNames.usernameSetup,
            personalizationKnown: true,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          isNull,
        );
      },
    );

    test(
      'redirects signed-out user on verifyEmail to landing and allows signed-in user on forgotPassword',
      () {
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: false,
            emailVerified: false,
            hasUsername: false,
            location: RouteNames.verifyEmail,
            personalizationKnown: false,
            personalizationComplete: false,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          RouteNames.landing,
        );
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: true,
            location: RouteNames.forgotPassword,
            personalizationKnown: true,
            personalizationComplete: true,
            personalizationSkipped: false,
            personalizationSeen: true,
            personalizationDismissedForUser: false,
          ),
          isNull,
        );
      },
    );

    test('redirects signed-in users off auth even when guest mode was active', () {
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: true,
          hasUsername: true,
          location: RouteNames.auth,
          personalizationKnown: true,
          personalizationComplete: true,
          personalizationSkipped: false,
          personalizationSeen: true,
          personalizationDismissedForUser: false,
          isGuestMode: true,
        ),
        RouteNames.home,
      );
      expect(
        appRedirectLocation(
          authIsLoading: false,
          isLoggedIn: true,
          emailVerified: true,
          hasUsername: true,
          location: RouteNames.auth,
          personalizationKnown: false,
          personalizationComplete: false,
          personalizationSkipped: false,
          personalizationSeen: false,
          personalizationDismissedForUser: false,
          isGuestMode: true,
        ),
        RouteNames.splash,
      );
    });
  });

  testWidgets(
    'AuthPage exits guest mode and navigates home when user signs in from pushed guest auth route',
    (tester) async {
      final fakeAuth = _FakeAuthNotifier();
      final fakeSignIn = _FakeSignInNotifier();
      late GoRouter router;
      late WidgetRef capturedRef;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith((_) => fakeAuth),
            signInStateProvider.overrideWith((_) => fakeSignIn),
            localeProvider.overrideWith((_) => const Locale('en')),
          ],
          child: Consumer(
            builder: (context, ref, _) {
              capturedRef = ref;
              router = GoRouter(
                initialLocation: RouteNames.profile,
                routes: [
                  GoRoute(
                    path: RouteNames.home,
                    builder: (_, _) =>
                        const Scaffold(body: Text('HOME_SCREEN')),
                  ),
                  GoRoute(
                    path: RouteNames.profile,
                    builder: (ctx, _) => Scaffold(
                      body: ElevatedButton(
                        onPressed: () => ctx.push(RouteNames.auth),
                        child: const Text('OPEN_AUTH'),
                      ),
                    ),
                  ),
                  GoRoute(
                    path: RouteNames.auth,
                    builder: (_, _) => const AuthPage(),
                  ),
                ],
              );

              return MaterialApp.router(
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      capturedRef.read(guestModeProvider.notifier).enterGuestMode();
      expect(capturedRef.read(guestModeProvider), isTrue);

      await tester.tap(find.text('OPEN_AUTH'));
      await tester.pumpAndSettle();
      expect(find.byType(AuthPage), findsOneWidget);

      fakeAuth.emitUser(
        const AppUser(
          id: 'user-1',
          email: 'chef@example.com',
          username: 'chef',
          emailVerified: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(capturedRef.read(guestModeProvider), isFalse);
      expect(find.byType(AuthPage), findsNothing);
      expect(find.text('HOME_SCREEN'), findsOneWidget);
    },
  );
}

Recipe _recipe(String id) {
  return Recipe(
    id: id,
    title: 'Test recipe',
    description: '',
    ingredients: const [],
    steps: const [],
    authorId: 'author-1',
    createdAt: DateTime.utc(2026),
    servings: 1,
    sourceType: 'manual',
    originalLanguage: 'en',
  );
}
