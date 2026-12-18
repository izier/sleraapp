import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:slera/features/nutrition/domain/entities/nutrition_info.dart';
import 'package:slera/features/recipe/data/datasources/recipe_remote_datasource.dart';
import 'package:slera/features/recipe/data/models/recipe_model.dart';
import 'package:slera/features/recipe/data/services/public_variation_service.dart';
import 'package:slera/features/recipe/domain/entities/ingredient.dart';
import 'package:slera/features/recipe/domain/entities/step.dart';
import 'package:slera/features/recipe_parser/data/services/recipe_import_service.dart';

void main() {
  const sampleNutrition = NutritionInfo(
    calories: 460,
    protein: 34,
    carbohydrates: 42,
    fat: 16,
    fiber: 6,
    sodium: 540,
    nutriScore: 'b',
    servingSize: '1 bowl',
    basis: 'per_serving',
    source: 'ai_estimate',
    confidence: 'medium',
  );

  final sampleRecipe = RecipeModel(
    id: 'rec_nutr_1',
    title: 'Sesame Chicken Bowl',
    description: 'Balanced high-protein bowl.',
    ingredients: const [
      Ingredient(
        id: 'ing_1',
        name: 'Chicken breast',
        displayName: '200 g chicken breast',
        quantity: 200,
        unit: 'g',
        ingredientId: 'chicken_breast',
      ),
    ],
    steps: const [Step(index: 0, instruction: 'Sear chicken until golden.')],
    authorId: 'user_1',
    createdAt: DateTime.utc(2026, 6, 1),
    servings: 2,
    sourceType: 'manual',
    originalLanguage: 'en',
    visibility: 'public',
    nutrition: sampleNutrition,
  );

  group('Recipe.nutrition persistence payloads', () {
    test('RecipeRemoteDataSourceImpl preserves nutrition on create and update', () {
      final rawMap = sampleRecipe.toMap();
      rawMap['unexpectedField'] = 'should_be_stripped';

      final createPayload = RecipeRemoteDataSourceImpl.filterCreatePayload(rawMap);
      final updatePayload = RecipeRemoteDataSourceImpl.filterUpdatePayload(rawMap);

      expect(createPayload.containsKey('unexpectedField'), isFalse);
      expect(updatePayload.containsKey('unexpectedField'), isFalse);
      expect(createPayload['nutrition'], isA<Map<String, dynamic>>());
      expect(updatePayload['nutrition'], isA<Map<String, dynamic>>());
      expect(createPayload['nutrition']['calories'], 460.0);
      expect(createPayload['nutrition']['basis'], 'per_serving');
      expect(updatePayload['nutrition']['source'], 'ai_estimate');
    });

    test('RecipeRemoteDataSourceImpl.updateRecipe writes nutrition: null when cleared while create omits null', () async {
      final bare = RecipeModel(
        id: 'rec_cleared_1',
        title: 'Plain Rice',
        description: 'Steamed rice.',
        ingredients: sampleRecipe.ingredients,
        steps: sampleRecipe.steps,
        authorId: 'user_1',
        createdAt: DateTime.utc(2026, 6, 1),
        servings: 2,
        sourceType: 'manual',
        originalLanguage: 'en',
        visibility: 'public',
      );

      final createPayload = RecipeRemoteDataSourceImpl.filterCreatePayload(
        bare.toMap(),
      );
      expect(createPayload.containsKey('nutrition'), isFalse);

      final fakeDoc = _FakeDocumentReference();
      final fakeFirestore = _FakeFirebaseFirestore(fakeDoc);
      final dataSource = RecipeRemoteDataSourceImpl(fakeFirestore);

      await dataSource.updateRecipe(bare);

      expect(fakeDoc.updatedPayloads, hasLength(1));
      final updated = fakeDoc.updatedPayloads.single;
      expect(updated.containsKey('nutrition'), isTrue);
      expect(updated['nutrition'], isNull);

      final withNutritionPayload =
          RecipeRemoteDataSourceImpl.buildUpdatePayload(sampleRecipe);
      expect(withNutritionPayload['nutrition'], isA<Map<String, dynamic>>());
      expect(withNutritionPayload['nutrition']['calories'], 460.0);
    });

    test('PublicVariationService.jsonPayloadForRecipe includes nutrition when present', () {
      final payload = PublicVariationService.jsonPayloadForRecipe(sampleRecipe);
      expect(payload['nutrition'], isA<Map<String, dynamic>>());
      expect(payload['nutrition']['calories'], 460.0);
      expect(payload['nutrition']['protein'], 34.0);
      expect(payload['nutrition']['confidence'], 'medium');

      final withoutNutrition = sampleRecipe.copyWith();
      final bare = RecipeModel(
        id: withoutNutrition.id,
        title: withoutNutrition.title,
        description: withoutNutrition.description,
        ingredients: withoutNutrition.ingredients,
        steps: withoutNutrition.steps,
        authorId: withoutNutrition.authorId,
        createdAt: withoutNutrition.createdAt,
        servings: withoutNutrition.servings,
        sourceType: withoutNutrition.sourceType,
        originalLanguage: withoutNutrition.originalLanguage,
      );
      expect(
        PublicVariationService.jsonPayloadForRecipe(bare).containsKey('nutrition'),
        isFalse,
      );
    });

    test('RecipeImportService.jsonPayloadForRecipe includes nutrition when present', () {
      final payload = RecipeImportService.jsonPayloadForRecipe(sampleRecipe);
      expect(payload['nutrition'], isA<Map<String, dynamic>>());
      expect(payload['nutrition']['calories'], 460.0);
      expect(payload['nutrition']['fiber'], 6.0);
      expect(payload['nutrition']['sodium'], 540.0);
    });
  });
}

class _FakeFirebaseFirestore implements FirebaseFirestore {
  _FakeFirebaseFirestore(this.docRef);

  final _FakeDocumentReference docRef;

  @override
  CollectionReference<Map<String, dynamic>> collection(String collectionPath) {
    return _FakeCollectionReference(docRef);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _FakeCollectionReference
    implements CollectionReference<Map<String, dynamic>> {
  _FakeCollectionReference(this.docRef);

  final _FakeDocumentReference docRef;

  @override
  DocumentReference<Map<String, dynamic>> doc([String? path]) => docRef;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// ignore: subtype_of_sealed_class
class _FakeDocumentReference
    implements DocumentReference<Map<String, dynamic>> {
  final List<Map<String, Object?>> updatedPayloads = [];

  @override
  Future<void> update(Map<Object, Object?> data) async {
    updatedPayloads.add({
      for (final entry in data.entries) entry.key.toString(): entry.value,
    });
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
