import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('localized feature flow contracts', () {
    test('English and Indonesian ARB files keep the same runtime keys', () {
      final en = _runtimeKeys(_readArb('lib/l10n/app_en.arb'));
      final id = _runtimeKeys(_readArb('lib/l10n/app_id.arb'));

      expect(id.difference(en), isEmpty);
      expect(en.difference(id), isEmpty);
      expect(en.length, greaterThan(900));
    });

    test('implemented app flows have localized user-facing labels', () {
      final en = _readArb('lib/l10n/app_en.arb');
      final id = _readArb('lib/l10n/app_id.arb');

      const requiredKeys = [
        'appName',
        'kitchen',
        'activity',
        'chat',
        'profile',
        'recipes',
        'pantry',
        'shopping',
        'searchTitle',
        'authLoginSubtitle',
        'personalizationIntro',
        'recipeParser',
        'recipeImported',
        'pantryRecommendationUsesSoon',
        'shoppingRecipeIngredientsAdded',
        'cookingDeductionMessage',
        'leftoversSaveMessage',
        'notifications',
        'chatShareToSlera',
        'voiceItemAddCount',
        'priceContributionStoreTypeLabel',
        'recipeCostGenerateCreditHint',
        'aiCreditMeterSubtitle',
        'rewardLoadError',
      ];

      for (final key in requiredKeys) {
        expect(
          en[key],
          isA<String>().having((value) => value, 'text', isNotEmpty),
        );
        expect(
          id[key],
          isA<String>().having((value) => value, 'text', isNotEmpty),
        );
      }
    });
  });
}

Map<String, dynamic> _readArb(String path) {
  final raw = File(path).readAsStringSync();
  return json.decode(raw) as Map<String, dynamic>;
}

Set<String> _runtimeKeys(Map<String, dynamic> arb) {
  return arb.keys.where((key) => !key.startsWith('@')).toSet();
}
