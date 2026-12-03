import '../../../nutrition/domain/entities/nutrition_info.dart';
import 'ingredient.dart';
import 'step.dart';

class Recipe {
  // manual | imported | variation

  const Recipe({
    required this.id,
    required this.title,
    required this.description,
    required this.ingredients,
    required this.steps,
    required this.authorId,
    required this.createdAt,
    required this.servings,
    required this.sourceType,
    this.sourceUrl,
    this.sourceAuthor,
    this.authorName,
    this.isVerifiedCreator = false,
    required this.originalLanguage,
    this.tags = const [],
    this.imageUrls = const [],
    this.videoUrl,
    this.videoDurationSeconds,
    this.mainImageUrl,
    this.thumbnailUrl,
    this.notes,
    this.portionSize,
    this.hardware = const [],
    this.originRegion,
    this.likesCount = 0,
    this.commentsCount = 0,
    this.savesCount = 0,
    this.plansCount = 0,
    this.repostsCount = 0,
    this.ratingAverage = 0,
    this.ratingCount = 0,
    this.isLikedByMe = false,
    this.isSavedByMe = false,
    this.isPlanned = false,
    this.translations = const {},
    this.variations = const {},
    this.visibility = 'public',
    this.parentRecipeId,
    this.variationKind,
    this.goalKey,
    this.generatedGoalSummary,
    this.relationshipGrade,
    this.relationshipReason,
    this.inspiredByRecipeId,
    this.inspiredByVariationRequest,
    this.nutrition,
  });

  final String id;
  final String title;
  final String description;
  final List<Ingredient> ingredients;
  final List<Step> steps;
  final String authorId;
  final DateTime createdAt;
  final int servings;
  final String sourceType;
  final String? sourceUrl;
  final String? sourceAuthor;
  final String? authorName;
  final bool? isVerifiedCreator;

  final String originalLanguage;
  final List<String> tags;
  final List<String> imageUrls;
  final String? videoUrl;
  final int? videoDurationSeconds;
  final String? mainImageUrl;
  final String? thumbnailUrl;
  final String? notes;
  final String? portionSize;
  final List<String> hardware;
  final String? originRegion;
  final int likesCount;
  final int commentsCount;
  final int savesCount;
  final int plansCount;
  final int repostsCount;
  final double ratingAverage;
  final int ratingCount;
  final bool isLikedByMe;
  final bool isSavedByMe;
  final bool isPlanned;
  final Map<String, dynamic> translations;
  final Map<String, Recipe> variations;
  final String visibility;
  final String? parentRecipeId;
  final String? variationKind;
  final String? goalKey;
  final String? generatedGoalSummary;
  final String? relationshipGrade;
  final String? relationshipReason;
  final String? inspiredByRecipeId;
  final String? inspiredByVariationRequest;
  final NutritionInfo? nutrition;

  Recipe copyWith({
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
    return Recipe(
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

  /// Whether this recipe is an externally imported third-party recipe rather
  /// than an original Slera user-authored recipe.
  bool get isExternalImport =>
      authorId == 'external_source' ||
      (sourceType == 'imported' && (sourceUrl?.trim().isNotEmpty ?? false));

  /// Human-readable original creator or source label for imported recipes.
  /// Returns `null` for non-imported user-authored recipes without [sourceAuthor].
  String? get resolvedSourceAuthor {
    final explicit = sourceAuthor?.trim();
    if (explicit != null && explicit.isNotEmpty) return explicit;
    if (sourceType != 'imported' && authorId != 'external_source') {
      return null;
    }
    final rawUrl = sourceUrl?.trim() ?? '';
    if (rawUrl.isNotEmpty) {
      final uri = Uri.tryParse(rawUrl);
      final host = (uri?.host ?? '').toLowerCase().replaceFirst('www.', '');
      if (host.contains('youtube.com') || host == 'youtu.be') return 'YouTube';
      if (host.contains('tiktok.com')) return 'TikTok';
      if (host.contains('instagram.com') || host == 'instagr.am') {
        return 'Instagram';
      }
      if (host.contains('facebook.com') || host == 'fb.watch') {
        return 'Facebook';
      }
      if (host.isNotEmpty) return host;
    }
    if (visibility == 'private') return null;
    return 'External Source';
  }
}
