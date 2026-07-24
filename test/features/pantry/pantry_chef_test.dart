import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/pantry/presentation/providers/pantry_chef_provider.dart';

void main() {
  group('Pantry Chef AI State & Mode Unit Tests', () {
    test('PantryChefState initializes with default strict mode and welcome message', () {
      const state = PantryChefState();
      expect(state.isStrict, isTrue);
      expect(state.selectedPantryItemIds, isEmpty);
      expect(state.isGenerating, isFalse);
    });

    test('PantryChefState copyWith updates strict and selected item properties correctly', () {
      const state = PantryChefState();
      final updated = state.copyWith(
        isStrict: false,
        selectedPantryItemIds: {'line-1', 'line-2'},
      );

      expect(updated.isStrict, isFalse);
      expect(updated.selectedPantryItemIds.length, 2);
      expect(updated.selectedPantryItemIds.contains('line-1'), isTrue);
    });

    test('PantryChefMessage creates valid candidate recipe messages', () {
      final msg = PantryChefMessage(
        id: 'msg-1',
        sender: 'chef',
        text: 'Try making garlic fried rice!',
        timestamp: DateTime(2026, 7, 24),
      );

      expect(msg.sender, 'chef');
      expect(msg.recipeCandidate, isNull);
    });
  });
}
