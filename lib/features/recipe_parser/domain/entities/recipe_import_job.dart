import '../../../recipe/domain/entities/recipe.dart';

enum RecipeImportStatus {
  idle,
  checkingDuplicate,
  processing,
  success,
  error,
  needsMoreContent,
}

class RecipeImportJob {
  const RecipeImportJob({
    required this.id,
    required this.userId,
    required this.input,
    this.sourceUrl,
    required this.status,
    this.parsedRecipe,
    this.error,
    required this.createdAt,
    this.updatedAt,
    this.reusedExistingRecipe = false,
  });

  final String id;
  final String userId;
  final String input;
  final String? sourceUrl;
  final RecipeImportStatus status;
  final Recipe? parsedRecipe;
  final String? error;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool reusedExistingRecipe;

  bool get isBusy =>
      status == RecipeImportStatus.checkingDuplicate ||
      status == RecipeImportStatus.processing;

  RecipeImportJob copyWith({
    String? id,
    String? userId,
    String? input,
    String? sourceUrl,
    RecipeImportStatus? status,
    Recipe? parsedRecipe,
    String? error,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? reusedExistingRecipe,
  }) {
    return RecipeImportJob(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      input: input ?? this.input,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      status: status ?? this.status,
      parsedRecipe: parsedRecipe ?? this.parsedRecipe,
      error: error ?? this.error,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      reusedExistingRecipe: reusedExistingRecipe ?? this.reusedExistingRecipe,
    );
  }
}
