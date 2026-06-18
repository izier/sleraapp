import 'package:bumbu/app/router/app_router.dart';
import 'package:bumbu/app/router/route_names.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('implemented app feature routes', () {
    test('exposes the current BUMBU product surface', () {
      final routesByFeature = <String, String>{
        'splash': RouteNames.splash,
        'landing': RouteNames.landing,
        'auth': RouteNames.auth,
        'forgot password': RouteNames.forgotPassword,
        'username setup': RouteNames.usernameSetup,
        'verify email': RouteNames.verifyEmail,
        'home discovery': RouteNames.home,
        'search': RouteNames.search,
        'kitchen hub': RouteNames.kitchen,
        'pantry': RouteNames.pantry,
        'shopping': RouteNames.shopping,
        'activity ledger': RouteNames.activity,
        'chat': RouteNames.chat,
        'profile': RouteNames.profile,
        'profile menu': RouteNames.profileMenu,
        'edit profile': RouteNames.editProfile,
        'household settings': RouteNames.householdSettings,
        'account settings': RouteNames.accountSettings,
        'preferences settings': RouteNames.preferencesSettings,
        'ai credits settings': RouteNames.aiCreditsSettings,
        'bumbu points settings': RouteNames.bumbuPointsSettings,
        'privacy safety settings': RouteNames.privacySafetySettings,
        'notification settings': RouteNames.notificationSettings,
        'billing plans settings': RouteNames.billingPlansSettings,
        'personalization': RouteNames.personalization,
        'onboarding': RouteNames.onboarding,
        'recipe editor': RouteNames.recipeEditor,
        'recipe detail root': RouteNames.recipeDetail,
        'cooking mode': RouteNames.cooking,
        'notifications': RouteNames.notifications,
        'chat room': RouteNames.chatRoom,
      };

      expect(routesByFeature, hasLength(31));
      expect(routesByFeature.values.toSet(), hasLength(routesByFeature.length));
      expect(routesByFeature['home discovery'], '/home');
      expect(routesByFeature['kitchen hub'], '/kitchen');
      expect(routesByFeature['activity ledger'], '/activity');
    });

    test('keeps nested feature routes under the right app sections', () {
      expect(RouteNames.pantry, startsWith(RouteNames.kitchen));
      expect(RouteNames.shopping, startsWith(RouteNames.kitchen));

      final profileSettingsRoutes = [
        RouteNames.profileMenu,
        RouteNames.editProfile,
        RouteNames.householdSettings,
        RouteNames.accountSettings,
        RouteNames.preferencesSettings,
        RouteNames.aiCreditsSettings,
        RouteNames.bumbuPointsSettings,
        RouteNames.privacySafetySettings,
        RouteNames.notificationSettings,
        RouteNames.billingPlansSettings,
      ];

      for (final route in profileSettingsRoutes) {
        expect(route, startsWith('${RouteNames.profile}/'));
      }
    });

    test('encodes dynamic recipe and user route ids', () {
      expect(
        RouteNames.recipeDetailPath('ayam bakar/1'),
        '/recipe/ayam%20bakar%2F1',
      );
      expect(
        RouteNames.recipeDetailPath('parent_1_var_halal'),
        '/recipe/parent_1_var_halal',
      );
      expect(
        RouteNames.recipeDetailPath('inspired recipe/1'),
        '/recipe/inspired%20recipe%2F1',
      );
      expect(
        RouteNames.userProfilePath('user name/42'),
        '/profile/user%20name%2F42',
      );
    });
  });

  group('implemented auth and onboarding gate flow', () {
    test(
      'moves a new signed-in user through username, verify, onboarding, home',
      () {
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
            emailVerified: false,
            hasUsername: true,
            location: RouteNames.home,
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
            emailVerified: true,
            hasUsername: true,
            location: RouteNames.home,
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
            location: RouteNames.onboarding,
            personalizationKnown: true,
            personalizationComplete: true,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          RouteNames.home,
        );
      },
    );

    test('does not block an already onboarded user from feature routes', () {
      for (final location in [
        RouteNames.home,
        RouteNames.search,
        RouteNames.kitchen,
        RouteNames.pantry,
        RouteNames.shopping,
        RouteNames.activity,
        RouteNames.chat,
        RouteNames.profile,
        RouteNames.recipeDetailPath('recipe-1'),
        RouteNames.cooking,
      ]) {
        expect(
          appRedirectLocation(
            authIsLoading: false,
            isLoggedIn: true,
            emailVerified: true,
            hasUsername: true,
            location: location,
            personalizationKnown: true,
            personalizationComplete: true,
            personalizationSkipped: false,
            personalizationSeen: false,
            personalizationDismissedForUser: false,
          ),
          isNull,
          reason: '$location should stay reachable',
        );
      }
    });
  });
}
