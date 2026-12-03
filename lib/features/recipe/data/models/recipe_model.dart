import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../nutrition/domain/entities/nutrition_info.dart';
import '../../../../shared/utils/number_utils.dart';
import '../../domain/entities/recipe.dart';
import '../../domain/entities/ingredient.dart';
import '../../domain/entities/step.dart';
import 'ingredient_model.dart';
import 'recipe_search_index.dart';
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
    super.videoDurationSeconds,
    super.mainImageUrl,
    super.thumbnailUrl,
    super.notes,
    super.portionSize,
    super.hardware = const [],
    super.originRegion,
    super.likesCount = 0,
    super.commentsCount = 0,
    super.savesCount = 0,
    super.plansCount = 0,
    super.repostsCount = 0,
    super.ratingAverage = 0,
    super.ratingCount = 0,
    super.isLikedByMe = false,
    super.isSavedByMe = false,
    super.isPlanned = false,
    super.translations = const {},
    super.variations = const {},
    super.visibility = 'public',
    super.authorName,
    super.isVerifiedCreator = false,
    super.parentRecipeId,
    super.variationKind,
    super.goalKey,
    super.generatedGoalSummary,
    super.relationshipGrade,
    super.relationshipReason,
    super.inspiredByRecipeId,
    super.inspiredByVariationRequest,
    super.nutrition,
  });

  factory RecipeModel.fromRecipe(Recipe recipe) {
    return RecipeModel(
      id: recipe.id,
      title: recipe.title,
      description: recipe.description,
      ingredients: recipe.ingredients,
      steps: recipe.steps,
      authorId: recipe.authorId,
      createdAt: recipe.createdAt,
      servings: recipe.servings,
      sourceType: recipe.sourceType,
      sourceUrl: recipe.sourceUrl,
      sourceAuthor: recipe.sourceAuthor,
      originalLanguage: recipe.originalLanguage,
      tags: recipe.tags,
      imageUrls: recipe.imageUrls,
      videoUrl: recipe.videoUrl,
      videoDurationSeconds: recipe.videoDurationSeconds,
      mainImageUrl: recipe.mainImageUrl,
      thumbnailUrl: recipe.thumbnailUrl,
      notes: recipe.notes,
      portionSize: recipe.portionSize,
      hardware: recipe.hardware,
      originRegion: recipe.originRegion,
      likesCount: recipe.likesCount,
      commentsCount: recipe.commentsCount,
      savesCount: recipe.savesCount,
      plansCount: recipe.plansCount,
      repostsCount: recipe.repostsCount,
      ratingAverage: recipe.ratingAverage,
      ratingCount: recipe.ratingCount,
      isLikedByMe: recipe.isLikedByMe,
      isSavedByMe: recipe.isSavedByMe,
      isPlanned: recipe.isPlanned,
      translations: recipe.translations,
      variations: recipe.variations,
      visibility: recipe.visibility,
      parentRecipeId: recipe.parentRecipeId,
      variationKind: recipe.variationKind,
      goalKey: recipe.goalKey,
      generatedGoalSummary: recipe.generatedGoalSummary,
      relationshipGrade: recipe.relationshipGrade,
      relationshipReason: recipe.relationshipReason,
      inspiredByRecipeId: recipe.inspiredByRecipeId,
      inspiredByVariationRequest: recipe.inspiredByVariationRequest,
      nutrition: recipe.nutrition,
    );
  }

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
    final sourceType = map['sourceType']?.toString() ?? 'manual';
    final visibility = _normalizeVisibility(map['visibility'], sourceType);

    return RecipeModel(
      id: id,
      title: map['title']?.toString() ?? '',
      description: map['description']?.toString() ?? '',
      ingredients: (map['ingredients'] as List? ?? [])
          .whereType<Map>()
          .map((e) => IngredientModel.fromMap(_asStringKeyedMap(e)))
          .toList(),
      steps: (map['steps'] as List? ?? [])
          .whereType<Map>()
          .map((e) => StepModel.fromMap(_asStringKeyedMap(e)))
          .toList(),
      authorId: map['authorId']?.toString() ?? '',
      createdAt: _dateTimeFromMap(map['createdAt']),
      servings: NumberUtils.safeParseInt(map['servings'], defaultValue: 1),
      sourceType: sourceType,
      sourceUrl: map['sourceUrl']?.toString(),
      sourceAuthor: map['sourceAuthor']?.toString(),
      originalLanguage: map['originalLanguage']?.toString() ?? 'en',
      tags: (map['tags'] as List? ?? []).map((e) => e.toString()).toList(),
      imageUrls: (map['imageUrls'] as List? ?? [])
          .map((e) => e.toString())
          .toList(),
      videoUrl: map['videoUrl']?.toString(),
      videoDurationSeconds: map['videoDurationSeconds'] != null
          ? NumberUtils.safeParseInt(map['videoDurationSeconds'])
          : null,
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
      savesCount: NumberUtils.safeParseInt(map['savesCount']),
      plansCount: NumberUtils.safeParseInt(map['plansCount']),
      repostsCount: NumberUtils.safeParseInt(map['repostsCount']),
      ratingAverage: NumberUtils.safeParseDouble(map['ratingAverage']),
      ratingCount: NumberUtils.safeParseInt(map['ratingCount']),
      isLikedByMe: false,
      isSavedByMe: false,
      isPlanned: false,
      translations: map['translations'] is Map
          ? _asStringKeyedMap(map['translations'] as Map)
          : const {},
      visibility: visibility,
      authorName: map['authorName']?.toString(),
      isVerifiedCreator: map['isVerifiedCreator'] == true,
      parentRecipeId: map['parentRecipeId']?.toString(),

      variationKind: map['variationKind']?.toString(),
      goalKey: map['goalKey']?.toString(),
      generatedGoalSummary: map['generatedGoalSummary']?.toString(),
      relationshipGrade: map['relationshipGrade']?.toString(),
      relationshipReason: map['relationshipReason']?.toString(),
      inspiredByRecipeId: map['inspiredByRecipeId']?.toString(),
      inspiredByVariationRequest: map['inspiredByVariationRequest']?.toString(),
      nutrition: map['nutrition'] is Map
          ? NutritionInfo.fromMap(_asStringKeyedMap(map['nutrition'] as Map))
          : null,
      variations: (map['variations'] as Map? ?? {}).map(
        (key, value) => MapEntry(
          key.toString(),
          RecipeModel.fromMap(
            '${id}_var_$key',
            value is Map ? _asStringKeyedMap(value) : null,
            currentUserId: currentUserId,
          ),
        ),
      ),
    );
  }

  static Map<String, dynamic> _asStringKeyedMap(Map raw) {
    return <String, dynamic>{
      for (final entry in raw.entries) entry.key.toString(): entry.value,
    };
  }

  @override
  RecipeModel copyWith({
    String? id,
    String? title,
    String? description,
    List<Ingredient>? ingredients,
    List<Step>? steps,
    String? authorId,
    DateTime? createdAt,
    int? servings,
    String? sourceType,
    String? sourceUrl,
    String? sourceAuthor,
    String? authorName,
    bool? isVerifiedCreator,
    String? originalLanguage,
    List<String>? tags,
    List<String>? imageUrls,
    String? videoUrl,
    int? videoDurationSeconds,
    String? mainImageUrl,
    String? thumbnailUrl,
    String? notes,
    String? portionSize,
    List<String>? hardware,
    String? originRegion,
    int? likesCount,
    int? commentsCount,
    int? savesCount,
    int? plansCount,
    int? repostsCount,
    double? ratingAverage,
    int? ratingCount,
    bool? isLikedByMe,
    bool? isSavedByMe,
    bool? isPlanned,
    Map<String, dynamic>? translations,
    Map<String, Recipe>? variations,
    String? visibility,
    String? parentRecipeId,
    String? variationKind,
    String? goalKey,
    String? generatedGoalSummary,
    String? relationshipGrade,
    String? relationshipReason,
    String? inspiredByRecipeId,
    String? inspiredByVariationRequest,
    NutritionInfo? nutrition,
  }) {
    return RecipeModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      authorId: authorId ?? this.authorId,
      createdAt: createdAt ?? this.createdAt,
      servings: servings ?? this.servings,
      sourceType: sourceType ?? this.sourceType,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      sourceAuthor: sourceAuthor ?? this.sourceAuthor,
      authorName: authorName ?? this.authorName,
      isVerifiedCreator: isVerifiedCreator ?? this.isVerifiedCreator,

      originalLanguage: originalLanguage ?? this.originalLanguage,
      tags: tags ?? this.tags,
      imageUrls: imageUrls ?? this.imageUrls,
      videoUrl: videoUrl ?? this.videoUrl,
      videoDurationSeconds: videoDurationSeconds ?? this.videoDurationSeconds,
      mainImageUrl: mainImageUrl ?? this.mainImageUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      notes: notes ?? this.notes,
      portionSize: portionSize ?? this.portionSize,
      hardware: hardware ?? this.hardware,
      originRegion: originRegion ?? this.originRegion,
      likesCount: likesCount ?? this.likesCount,
      commentsCount: commentsCount ?? this.commentsCount,
      savesCount: savesCount ?? this.savesCount,
      plansCount: plansCount ?? this.plansCount,
      repostsCount: repostsCount ?? this.repostsCount,
      ratingAverage: ratingAverage ?? this.ratingAverage,
      ratingCount: ratingCount ?? this.ratingCount,
      isLikedByMe: isLikedByMe ?? this.isLikedByMe,
      isSavedByMe: isSavedByMe ?? this.isSavedByMe,
      isPlanned: isPlanned ?? this.isPlanned,
      translations: translations ?? this.translations,
      variations: variations ?? this.variations,
      visibility: visibility ?? this.visibility,
      parentRecipeId: parentRecipeId ?? this.parentRecipeId,
      variationKind: variationKind ?? this.variationKind,
      goalKey: goalKey ?? this.goalKey,
      generatedGoalSummary: generatedGoalSummary ?? this.generatedGoalSummary,
      relationshipGrade: relationshipGrade ?? this.relationshipGrade,
      relationshipReason: relationshipReason ?? this.relationshipReason,
      inspiredByRecipeId: inspiredByRecipeId ?? this.inspiredByRecipeId,
      inspiredByVariationRequest:
          inspiredByVariationRequest ?? this.inspiredByVariationRequest,
      nutrition: nutrition ?? this.nutrition,
    );
  }

  Map<String, dynamic> toMap({bool includeSearchIndex = true}) {
    final data = {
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
      if (videoDurationSeconds != null)
        'videoDurationSeconds': videoDurationSeconds,
      'mainImageUrl': mainImageUrl,
      'thumbnailUrl': thumbnailUrl,
      'notes': notes,
      'portionSize': portionSize,
      'hardware': hardware,
      'originRegion': originRegion,
      'translations': translations,
      'visibility': visibility,
      'parentRecipeId': parentRecipeId,
      'variationKind': variationKind,
      'goalKey': goalKey,
      'generatedGoalSummary': generatedGoalSummary,
      'relationshipGrade': relationshipGrade,
      'relationshipReason': relationshipReason,
      'inspiredByRecipeId': inspiredByRecipeId,
      'inspiredByVariationRequest': inspiredByVariationRequest,
      if (nutrition != null) 'nutrition': nutrition!.toMap(),
      'variations': variations.map((key, value) {
        return MapEntry(
          key,
          RecipeModel.fromRecipe(
            value,
          ).toMap(includeSearchIndex: includeSearchIndex),
        );
      }),
    };

    if (includeSearchIndex) {
      final indexFields = RecipeSearchIndex.fieldsFor(this);
      // Ensure we don't have duplicate visibility or unexpected fields
      data.addAll(indexFields);
    }

    return data;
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
      'ingredientId': ingredient.ingredientId,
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
      'videoUrls': step.videoUrls,
      'videoTimestamp': step.videoTimestamp,
      'videoEndTimestamp': step.videoEndTimestamp,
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

  static String _normalizeVisibility(dynamic value, String sourceType) {
    final visibility = value?.toString();
    if (visibility == 'public' ||
        visibility == 'private' ||
        visibility == 'draft') {
      return visibility!;
    }
    return sourceType == 'imported' ? 'private' : 'public';
  }
}
