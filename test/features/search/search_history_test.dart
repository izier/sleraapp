import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:slera/features/personalization/presentation/providers/personalization_provider.dart';
import 'package:slera/features/search/domain/entities/search_history_entry.dart';
import 'package:slera/features/search/domain/services/search_history_service.dart';
import 'package:slera/features/search/domain/services/search_recommendation_service.dart';
import 'package:slera/features/search/presentation/providers/search_history_provider.dart';
import 'package:slera/features/search/presentation/widgets/search_suggestions_view.dart';
import 'package:slera/l10n/app_localizations.dart';

class MockPersonalizationNotifier extends PersonalizationNotifier {
  @override
  Future<UserPersonalization> build() async => UserPersonalization.empty();
}

void main() {
  group('SearchHistoryService Unit Tests', () {
    late SearchHistoryService service;

    setUp(() {
      service = SearchHistoryService(maxEntries: 5);
    });

    test('starts with empty history for all scopes', () {
      expect(service.getHistory(SearchScope.explore), isEmpty);
      expect(service.getHistory(SearchScope.marketRadar), isEmpty);
      expect(service.getHistory(SearchScope.openFoodFacts), isEmpty);
    });

    test('adds queries and preserves newest first order', () async {
      await service.addQuery(SearchScope.explore, 'Rendang');
      await service.addQuery(SearchScope.explore, 'Nasi Goreng');

      final history = service.getHistory(SearchScope.explore);
      expect(history, equals(['Nasi Goreng', 'Rendang']));
    });

    test('deduplicates queries case-insensitively while updating position', () async {
      await service.addQuery(SearchScope.explore, 'rendang');
      await service.addQuery(SearchScope.explore, 'Soto');
      await service.addQuery(SearchScope.explore, 'Rendang');

      final history = service.getHistory(SearchScope.explore);
      expect(history, equals(['Rendang', 'Soto']));
    });

    test('ignores empty or whitespace-only queries', () async {
      await service.addQuery(SearchScope.explore, '');
      await service.addQuery(SearchScope.explore, '   ');

      expect(service.getHistory(SearchScope.explore), isEmpty);
    });

    test('caps history at maxEntries', () async {
      for (int i = 1; i <= 8; i++) {
        await service.addQuery(SearchScope.explore, 'Query $i');
      }

      final history = service.getHistory(SearchScope.explore);
      expect(history.length, equals(5));
      expect(history.first, equals('Query 8'));
      expect(history.last, equals('Query 4'));
    });

    test('isolates history across different scopes', () async {
      await service.addQuery(SearchScope.explore, 'Rendang Sapi');
      await service.addQuery(SearchScope.marketRadar, 'Beras Medium');
      await service.addQuery(SearchScope.pantry, 'Garam');

      expect(service.getHistory(SearchScope.explore), equals(['Rendang Sapi']));
      expect(service.getHistory(SearchScope.marketRadar), equals(['Beras Medium']));
      expect(service.getHistory(SearchScope.pantry), equals(['Garam']));
    });

    test('removes specific query cleanly', () async {
      await service.addQuery(SearchScope.explore, 'Ayam Bakar');
      await service.addQuery(SearchScope.explore, 'Ikan Bakar');

      await service.removeQuery(SearchScope.explore, 'ayam bakar');

      expect(service.getHistory(SearchScope.explore), equals(['Ikan Bakar']));
    });

    test('clears entire history for a scope', () async {
      await service.addQuery(SearchScope.explore, 'Item 1');
      await service.addQuery(SearchScope.explore, 'Item 2');
      await service.addQuery(SearchScope.marketRadar, 'Beras');

      await service.clearHistory(SearchScope.explore);

      expect(service.getHistory(SearchScope.explore), isEmpty);
      expect(service.getHistory(SearchScope.marketRadar), equals(['Beras']));
    });
  });

  group('SearchRecommendationService Unit Tests', () {
    late SearchHistoryService historyService;
    late SearchRecommendationService recommendationService;

    setUp(() {
      historyService = SearchHistoryService();
      recommendationService = SearchRecommendationService(historyService);
    });

    test('returns recent history and popular recommendations when query is empty', () async {
      await historyService.addQuery(SearchScope.explore, 'Sup Iga');

      final suggestions = recommendationService.getSuggestions(
        scope: SearchScope.explore,
        query: '',
        limit: 6,
      );

      expect(suggestions.first.query, equals('Sup Iga'));
      expect(suggestions.first.isHistory, isTrue);

      final popularOnes = suggestions.where((s) => !s.isHistory).toList();
      expect(popularOnes, isNotEmpty);
      expect(popularOnes.any((s) => s.query.contains('Nasi Goreng')), isTrue);
    });

    test('prioritizes matching history entries over catalog suggestions', () async {
      await historyService.addQuery(SearchScope.explore, 'Ayam Geprek Spesial');

      final suggestions = recommendationService.getSuggestions(
        scope: SearchScope.explore,
        query: 'ayam',
      );

      expect(suggestions.first.query, equals('Ayam Geprek Spesial'));
      expect(suggestions.first.isHistory, isTrue);

      final catalogMatches = suggestions.where((s) => !s.isHistory).toList();
      expect(catalogMatches.any((s) => s.query.contains('Ayam')), isTrue);
    });

    test('returns scope-specific recommendations for marketRadar', () {
      final suggestions = recommendationService.getSuggestions(
        scope: SearchScope.marketRadar,
        query: 'beras',
      );

      expect(suggestions.any((s) => s.query.contains('Beras')), isTrue);
      expect(suggestions.every((s) => s.category == 'Bahan Pokok' || s.isHistory), isTrue);
    });

    test('returns scope-specific recommendations for openFoodFacts', () {
      final suggestions = recommendationService.getSuggestions(
        scope: SearchScope.openFoodFacts,
        query: 'indomie',
      );

      expect(suggestions.any((s) => s.query.contains('Indomie')), isTrue);
    });

    test('returns region-specific popular recommendations for explore', () {
      final ykSuggestions = recommendationService.getSuggestions(
        scope: SearchScope.explore,
        region: 'DI Yogyakarta',
      );
      expect(ykSuggestions.any((s) => s.query.contains('Gudeg Jogja')), isTrue);

      final baliSuggestions = recommendationService.getSuggestions(
        scope: SearchScope.explore,
        region: 'Bali',
      );
      expect(baliSuggestions.any((s) => s.query.contains('Ayam Betutu')), isTrue);

      final usaSuggestions = recommendationService.getSuggestions(
        scope: SearchScope.explore,
        region: 'USA',
      );
      expect(usaSuggestions.any((s) => s.query.contains('Mac and Cheese')), isTrue);

      final japanSuggestions = recommendationService.getSuggestions(
        scope: SearchScope.explore,
        region: 'Japan',
      );
      expect(japanSuggestions.any((s) => s.query.contains('Ramen Shoyu')), isTrue);
    });

    test('returns cuisine-specific popular recommendations when cuisinePreferences is provided', () {
      final suggestions = recommendationService.getSuggestions(
        scope: SearchScope.explore,
        region: 'Indonesia',
        cuisinePreferences: ['Japanese', 'Korean'],
        limit: 10,
      );

      expect(suggestions.any((s) => s.query.contains('Ramen Shoyu') || s.query.contains('Chicken Katsu Curry')), isTrue);
      expect(suggestions.any((s) => s.query.contains('Tteokbokki Spicy') || s.query.contains('Kimchi Jjigae')), isTrue);
    });

    test('matches international cuisine catalog dishes during query autocomplete', () {
      final suggestions = recommendationService.getSuggestions(
        scope: SearchScope.explore,
        query: 'katsu',
      );

      expect(suggestions.any((s) => s.query.contains('Chicken Katsu Curry')), isTrue);

      final tacoSuggestions = recommendationService.getSuggestions(
        scope: SearchScope.explore,
        query: 'tacos',
      );

      expect(tacoSuggestions.any((s) => s.query.contains('Tacos al Pastor')), isTrue);
    });
  });

  group('SearchSuggestionsView Widget Tests', () {
    testWidgets('renders recent searches and handles query selection and removal', (tester) async {
      final container = ProviderContainer(
        overrides: [
          personalizationProvider.overrideWith(() => MockPersonalizationNotifier()),
        ],
      );
      addTearDown(container.dispose);

      final historyNotifier = container.read(
        searchHistoryProvider(SearchScope.explore).notifier,
      );
      await historyNotifier.addQuery('Rendang Padang');
      await historyNotifier.addQuery('Sate Kambing');

      String? selectedQuery;

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en')],
            home: Scaffold(
              body: SearchSuggestionsView(
                scope: SearchScope.explore,
                query: '',
                onSelect: (q) => selectedQuery = q,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify recent searches header and chips
      expect(find.text('Recent Searches'), findsOneWidget);
      expect(find.text('Rendang Padang'), findsOneWidget);
      expect(find.text('Sate Kambing'), findsOneWidget);
      expect(find.text('Popular Searches'), findsOneWidget);

      // Tap on chip to select
      await tester.tap(find.text('Rendang Padang'));
      await tester.pumpAndSettle();
      expect(selectedQuery, equals('Rendang Padang'));

      // Tap on clear history button
      await tester.tap(find.text('Clear History'));
      await tester.pumpAndSettle();

      expect(find.text('Rendang Padang'), findsNothing);
      expect(find.text('Sate Kambing'), findsNothing);
    });

    testWidgets('renders live autocomplete matches when typing', (tester) async {
      String? selectedQuery;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            personalizationProvider.overrideWith(() => MockPersonalizationNotifier()),
          ],
          child: MaterialApp(
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [Locale('en')],
            home: Scaffold(
              body: SearchSuggestionsView(
                scope: SearchScope.explore,
                query: 'nasi',
                onSelect: (q) => selectedQuery = q,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Should suggest Nasi Goreng
      expect(find.textContaining('Nasi'), findsWidgets);

      await tester.tap(find.textContaining('Nasi').first);
      await tester.pumpAndSettle();

      expect(selectedQuery, isNotNull);
    });
  });
}
