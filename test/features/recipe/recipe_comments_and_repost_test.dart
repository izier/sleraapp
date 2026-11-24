import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/core/monetization/ai_credit_policy.dart';
import 'package:slera/features/recipe/data/models/recipe_model.dart';
import 'package:slera/features/social/presentation/providers/social_actions_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/widgets/badges/user_tier_badge.dart';

void main() {
  group('Recipe repost model & overrides', () {
    test('RecipeModel.fromMap parses repostsCount and omits it in toMap', () {
      final parsed = RecipeModel.fromMap('recipe-1', {
        'title': 'Nasi Goreng',
        'authorId': 'user-1',
        'repostsCount': 12,
      });
      expect(parsed.repostsCount, 12);

      final defaulted = RecipeModel.fromMap('recipe-2', {
        'title': 'Soto',
        'authorId': 'user-1',
      });
      expect(defaulted.repostsCount, 0);

      final serialized = parsed.toMap();
      expect(serialized.containsKey('repostsCount'), isFalse);
    });

    test('RecipeSocialOverride tracks optimistic repost state and delta', () {
      const initial = RecipeSocialOverride();
      expect(initial.isReposted, isNull);
      expect(initial.repostsDelta, 0);

      final updated = initial.copyWith(
        isReposted: true,
        repostsDelta: initial.repostsDelta + 1,
      );
      expect(updated.isReposted, isTrue);
      expect(updated.repostsDelta, 1);
    });
  });

  group('UserTierBadge', () {
    Widget wrapBadge(SubscriptionTier tier) {
      return MaterialApp(
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        locale: const Locale('en'),
        home: Scaffold(body: Center(child: UserTierBadge(tier: tier))),
      );
    }

    testWidgets('hides badge for free users and renders for plus and pro', (
      tester,
    ) async {
      await tester.pumpWidget(wrapBadge(SubscriptionTier.free));
      expect(find.byType(Tooltip), findsNothing);

      await tester.pumpWidget(wrapBadge(SubscriptionTier.plus));
      expect(find.byType(Tooltip), findsOneWidget);

      await tester.pumpWidget(wrapBadge(SubscriptionTier.pro));
      expect(find.byType(Tooltip), findsOneWidget);
    });
  });
}
