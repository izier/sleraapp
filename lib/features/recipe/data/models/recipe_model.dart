import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../shared/utils/number_utils.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/step.dart';
import 'ingredient_model.dart';
import 'step_model.dart';

class RecipeModel extends Recipe {
  const RecipeModel({
    required super.id,
    required super.title,
    required super.description,
    required super.ingredients,
    required super.steps,
    required super.authorId,
    required super.createdAt,
    required super.servings,
    required super.sourceType,
    super.sourceUrl,
    super.sourceAuthor,
    required super.originalLanguage,
    super.tags = const [],
    super.imageUrls = const [],
    super.videoUrl,
    super.mainImageUrl,
    super.thumbnailUrl,
    super.notes,
    super.portionSize,
    super.hardware = const [],
    super.originRegion,
    super.likesCount = 0,
    super.commentsCount = 0,
    super.isLikedByMe = false,
    super.isSavedByMe = false,
    super.isPlanned = false,
    super.translations = const {},
    super.variations = const {},
  });

  factory RecipeModel.fromMap(
    String id,
    Map<String, dynamic>? map, {
    String? currentUserId,
  }) {
    if (map == null) {
      return RecipeModel(
        id: id,
        title: 'Unknown',
        description: '',
        ingredients: const [],
        steps: const [],
        authorId: '',
        createdAt: DateTime.now(),
        servings: 1,
        sourceType: 'manual',
        originalLanguage: 'en',
      );
    }
    final likes = (map['likes'] as Map? ?? {});
    final saves = (map['saves'] as Map? ?? {});
    final plans = (map['plans'] as Map? ?? {});

    return RecipeModel(
      id: id,
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      ingredients: (map['ingredients'] as List? ?? [])
          .map((e) => IngredientModel.fromMap(e as Map<String, dynamic>? ?? {}))
          .toList(),
      steps: (map['steps'] as List? ?? [])
          .map((e) => StepModel.fromMap(e as Map<String, dynamic>? ?? {}))
          .toList(),
      authorId: map['authorId']?.toString() ?? '',
      createdAt: _dateTimeFromMap(map['createdAt']),
      servings: NumberUtils.safeParseInt(map['servings'], defaultValue: 1),
      sourceType: map['sourceType']?.toString() ?? 'manual',
      sourceUrl: map['sourceUrl']?.toString(),
      sourceAuthor: map['sourceAuthor']?.toString(),
      originalLanguage: map['originalLanguage']?.toString() ?? 'en',
      tags: (map['tags'] as List? ?? []).map((e) => e.toString()).toList(),
      imageUrls: (map['imageUrls'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      videoUrl: map['videoUrl']?.toString(),
      mainImageUrl: map['mainImageUrl']?.toString(),
      thumbnailUrl: map['thumbnailUrl']?.toString(),
      notes: map['notes']?.toString(),
      portionSize: map['portionSize']?.toString(),
      hardware: (map['hardware'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      originRegion: map['originRegion']?.toString(),
      likesCount: NumberUtils.safeParseInt(map['likesCount']),
      commentsCount: NumberUtils.safeParseInt(map['commentsCount']),
      isLikedByMe: currentUserId != null && likes[currentUserId] == true,
      isSavedByMe: currentUserId != null && saves[currentUserId] == true,
      isPlanned: currentUserId != null && plans[currentUserId] == true,
      translations: Map<String, dynamic>.from(map['translations'] ?? {}),
      variations: (map['variations'] as Map? ?? {}).map(
        (key, value) => MapEntry(
          key.toString(),
          RecipeModel.fromMap(
            '${id}_var_$key',
            value as Map<String, dynamic>?,
            currentUserId: currentUserId,
          ),
        ),
      ),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'title': title,
      'description': description,
      'ingredients': ingredients.map(_ingredientToMap).toList(),
      'steps': steps.map(_stepToMap).toList(),
      'authorId': authorId,
      'createdAt': Timestamp.fromDate(createdAt),
      'servings': servings,
      'sourceType': sourceType,
      'sourceUrl': sourceUrl,
      'sourceAuthor': sourceAuthor,
      'originalLanguage': originalLanguage,
      'tags': tags,
      'imageUrls': imageUrls,
      'videoUrl': videoUrl,
      'mainImageUrl': mainImageUrl,
      'thumbnailUrl': thumbnailUrl,
      'notes': notes,
      'portionSize': portionSize,
      'hardware': hardware,
      'originRegion': originRegion,
      'translations': translations,
      'variations': variations.map((key, value) {
        if (value is RecipeModel) return MapEntry(key, value.toMap());
        // Fallback for generic Recipe entity if it's not a model
        return MapEntry(key, {
          'title': value.title,
          'description': value.description,
          'ingredients': value.ingredients.map(_ingredientToMap).toList(),
          'steps': value.steps.map(_stepToMap).toList(),
          'authorId': value.authorId,
          'createdAt': Timestamp.fromDate(value.createdAt),
          'servings': value.servings,
          'sourceType': value.sourceType,
          'sourceUrl': value.sourceUrl,
          'sourceAuthor': value.sourceAuthor,
          'originalLanguage': value.originalLanguage,
          'tags': value.tags,
          'imageUrls': value.imageUrls,
          'videoUrl': value.videoUrl,
          'mainImageUrl': value.mainImageUrl,
          'thumbnailUrl': value.thumbnailUrl,
          'notes': value.notes,
          'portionSize': value.portionSize,
          'hardware': value.hardware,
          'originRegion': value.originRegion,
        });
      }),
    };
  }

  Map<String, dynamic> _ingredientToMap(Ingredient ingredient) {
    if (ingredient is IngredientModel) {
      return ingredient.toMap();
    }

    return {
      'id': ingredient.id,
      'name': ingredient.name,
      'displayName': ingredient.displayName,
      'quantity': ingredient.quantity,
      'unit': ingredient.unit,
      'note': ingredient.note,
    };
  }

  Map<String, dynamic> _stepToMap(Step step) {
    if (step is StepModel) {
      return step.toMap();
    }

    return {
      'index': step.index,
      'instruction': step.instruction,
      'timers': step.timers,
      'imageUrls': step.imageUrls,
      'videoUrl': step.videoUrl,
      'videoTimestamp': step.videoTimestamp,
    };
  }

  static DateTime _dateTimeFromMap(dynamic value) {
    if (value is DateTime) return value;
    if (value is Timestamp) return value.toDate();
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.now();
    }

    return DateTime.now();
  }
}
