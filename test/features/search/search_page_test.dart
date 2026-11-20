import 'dart:io';
import 'dart:async';
import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/features/search/presentation/pages/search_page.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/auth/domain/entities/app_user.dart';
import 'package:slera/core/feature_flags/app_features.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/services/feature_flags/feature_flag_service.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_providers.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/profile/presentation/providers/social_provider.dart';
import 'package:slera/features/social/presentation/providers/video_post_provider.dart';
import 'package:slera/features/profile/domain/entities/user_profile.dart';
import 'package:flutter_riverpod/legacy.dart';

class MockAuthNotifier extends StateNotifier<AsyncValue<AppUser?>>
    implements AuthNotifier {
  MockAuthNotifier(AppUser? user) : super(AsyncValue.data(user));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class MockPersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty();
}

class _MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _MockHttpClient();
  }
}

class _MockHttpClient implements HttpClient {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _MockHttpOverrides();
  });

  testWidgets('SearchPage renders with Recipes, Bites, and Accounts tabs', (
    tester,
  ) async {
    const mockUser = AppUser(
      id: 'user_1',
      email: 'user@slera.app',
      username: 'chef_slera',
      displayName: 'Chef Slera',
      subscriptionTier: SubscriptionTier.free,
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          isFeatureGloballyEnabledProvider(
            AppFeature.bitesVideoFeed,
          ).overrideWithValue(true),
          authStateProvider.overrideWith((ref) => MockAuthNotifier(mockUser)),
          pantryLinesProvider.overrideWith((ref) => Stream.value([])),
          videoPostsProvider.overrideWith((ref) => Stream.value([])),
          userProfilesProvider.overrideWith((ref) => <UserProfile>[]),
          personalizationProvider.overrideWith(
            () => MockPersonalizationNotifier(),
          ),
        ],
        child: const MaterialApp(
          localizationsDelegates: [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: [Locale('en')],
          home: SearchPage(),
        ),
      ),
    );

    await tester.pumpAndSettle();

    // Verify Search title and Tabs
    expect(find.text('Recipes'), findsAtLeast(1));
    expect(find.text('Bites'), findsOneWidget);
    expect(find.text('Lists'), findsOneWidget);
    expect(find.text('Creators'), findsOneWidget);

    // Verify advanced filter Settings button is present
    final filterButton = find.byTooltip('Filters');
    expect(filterButton, findsOneWidget);

    // Tap the filter button to open the filter bottom sheet
    await tester.tap(filterButton);
    await tester.pumpAndSettle();

    // Verify filter categories inside the Bottom Sheet
    expect(find.text('Filter Recipes'), findsOneWidget);
    expect(find.text('Difficulty'), findsOneWidget);
    expect(find.text('Max Cooking Time'), findsOneWidget);
    expect(find.text('Pantry Inventory Match'), findsOneWidget);
    expect(find.text('Hide recipes containing my allergens'), findsOneWidget);
  });
}
