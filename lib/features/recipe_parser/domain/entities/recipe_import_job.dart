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
    this.parsedRecipes = const [],
    this.error,
    this.importedRecipeId,
    this.importedRecipeIds = const [],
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
  final List<Recipe> parsedRecipes;
  final String? error;
  final String? importedRecipeId;
  final List<String> importedRecipeIds;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final bool reusedExistingRecipe;
  final List<GeneratedIngredientPriceEstimate> nationalPriceEstimates;
  final Map<String, dynamic> priceEstimateSummary;

  List<Recipe> get allParsedRecipes {
    if (parsedRecipes.isNotEmpty) return parsedRecipes;
    if (parsedRecipe != null) return [parsedRecipe!];
    return const [];
  }

  List<String> get allImportedRecipeIds {
    if (importedRecipeIds.isNotEmpty) return importedRecipeIds;
    if (importedRecipeId != null && importedRecipeId!.isNotEmpty) {
      return [importedRecipeId!];
    }
    return const [];
  }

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
    List<Recipe>? parsedRecipes,
    String? error,
    String? importedRecipeId,
    List<String>? importedRecipeIds,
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
      parsedRecipes: parsedRecipes ?? this.parsedRecipes,
      error: error ?? this.error,
      importedRecipeId: importedRecipeId ?? this.importedRecipeId,
      importedRecipeIds: importedRecipeIds ?? this.importedRecipeIds,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      reusedExistingRecipe: reusedExistingRecipe ?? this.reusedExistingRecipe,
      nationalPriceEstimates:
          nationalPriceEstimates ?? this.nationalPriceEstimates,
      priceEstimateSummary: priceEstimateSummary ?? this.priceEstimateSummary,
    );
  }
}
