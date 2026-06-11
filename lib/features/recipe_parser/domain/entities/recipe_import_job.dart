import '../../../recipe/domain/entities/recipe.dart';
import '../../../shopping/domain/entities/generated_ingredient_price_estimate.dart';

enum RecipeImportStatus {
  idle,
  checkingDuplicate,
  processing,
  importing,
  imported,
  importError,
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
    this.importedRecipeId,
    required this.createdAt,
    this.updatedAt,
    this.reusedExistingRecipe = false,
    this.nationalPriceEstimates = const [],
    this.priceEstimateSummary = const {},
  });

  final String id;
  final String userId;
  final String input;
  final String? sourceUrl;
  final RecipeImportStatus status;
  final Recipe? parsedRecipe;
  final String? error;
  final String? importedRecipeId;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool reusedExistingRecipe;
  final List<GeneratedIngredientPriceEstimate> nationalPriceEstimates;
  final Map<String, dynamic> priceEstimateSummary;

  bool get isBusy =>
      status == RecipeImportStatus.checkingDuplicate ||
      status == RecipeImportStatus.processing ||
      status == RecipeImportStatus.importing;

  RecipeImportJob copyWith({
    String? id,
    String? userId,
    String? input,
    String? sourceUrl,
    RecipeImportStatus? status,
    Recipe? parsedRecipe,
    String? error,
    String? importedRecipeId,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? reusedExistingRecipe,
    List<GeneratedIngredientPriceEstimate>? nationalPriceEstimates,
    Map<String, dynamic>? priceEstimateSummary,
  }) {
    return RecipeImportJob(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      input: input ?? this.input,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      status: status ?? this.status,
      parsedRecipe: parsedRecipe ?? this.parsedRecipe,
      error: error ?? this.error,
      importedRecipeId: importedRecipeId ?? this.importedRecipeId,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      reusedExistingRecipe: reusedExistingRecipe ?? this.reusedExistingRecipe,
      nationalPriceEstimates:
          nationalPriceEstimates ?? this.nationalPriceEstimates,
      priceEstimateSummary: priceEstimateSummary ?? this.priceEstimateSummary,
    );
  }
}
