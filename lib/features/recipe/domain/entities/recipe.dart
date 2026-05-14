import 'ingredient.dart';
import 'step.dart';

class Recipe {
  // manual | imported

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
    required this.originalLanguage,
    this.tags = const [],
    this.imageUrls = const [],
    this.videoUrl,
    this.mainImageUrl,
    this.thumbnailUrl,
    this.translations = const {},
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
  final String originalLanguage;
  final List<String> tags;
  final List<String> imageUrls;
  final String? videoUrl;
  final String? mainImageUrl;
  final String? thumbnailUrl;
  final Map<String, dynamic> translations;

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
    String? originalLanguage,
    List<String>? tags,
    List<String>? imageUrls,
    String? videoUrl,
    String? mainImageUrl,
    String? thumbnailUrl,
    Map<String, dynamic>? translations,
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
      originalLanguage: originalLanguage ?? this.originalLanguage,
      tags: tags ?? this.tags,
      imageUrls: imageUrls ?? this.imageUrls,
      videoUrl: videoUrl ?? this.videoUrl,
      mainImageUrl: mainImageUrl ?? this.mainImageUrl,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      translations: translations ?? this.translations,
    );
  }
}
