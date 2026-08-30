import 'package:equatable/equatable.dart';
import '../../../recipe/domain/entities/ingredient.dart';
import '../../../recipe/domain/entities/recipe.dart';

enum MealPrepPhaseType {
  miseEnPlace,
  marinateAndSeason,
  longCookKickoff,
  activeCooking,
  portionAndStore;

  String get id => name;

  String get labelEn => switch (this) {
        MealPrepPhaseType.miseEnPlace => 'Phase 1: Chopping & Mise en Place',
        MealPrepPhaseType.marinateAndSeason => 'Phase 2: Marinating & Protein Prep',
        MealPrepPhaseType.longCookKickoff => 'Phase 3: Long-Cook & Oven Kickoff',
        MealPrepPhaseType.activeCooking => 'Phase 4: Active Stovetop Assembly',
        MealPrepPhaseType.portionAndStore => 'Phase 5: Portioning & Storage',
      };

  String get labelId => switch (this) {
        MealPrepPhaseType.miseEnPlace => 'Fase 1: Potong & Persiapan Bahan',
        MealPrepPhaseType.marinateAndSeason => 'Fase 2: Marinasi & Olah Protein',
        MealPrepPhaseType.longCookKickoff => 'Fase 3: Masak Lambat & Oven Duluan',
        MealPrepPhaseType.activeCooking => 'Fase 4: Masak Tumis & Kompor Aktif',
        MealPrepPhaseType.portionAndStore => 'Fase 5: Porsi & Penyimpanan Wadah',
      };

  String get emoji => switch (this) {
        MealPrepPhaseType.miseEnPlace => '🔪',
        MealPrepPhaseType.marinateAndSeason => '🥩',
        MealPrepPhaseType.longCookKickoff => '🔥',
        MealPrepPhaseType.activeCooking => '🍳',
        MealPrepPhaseType.portionAndStore => '🍱',
      };
}

class MealPrepBatchRecipe extends Equatable {
  const MealPrepBatchRecipe({
    required this.recipe,
    required this.targetServings,
    required this.multiplier,
    required this.scaledIngredients,
  });

  final Recipe recipe;
  final int targetServings;
  final double multiplier;
  final List<Ingredient> scaledIngredients;

  @override
  List<Object?> get props => [recipe.id, targetServings, multiplier, scaledIngredients];
}

class MealPrepTask extends Equatable {
  const MealPrepTask({
    required this.id,
    required this.phase,
    required this.title,
    required this.instruction,
    required this.sourceRecipeTitles,
    this.estimatedMinutes = 5,
    this.isCompleted = false,
    this.chefTip,
    this.relatedIngredients = const [],
  });

  final String id;
  final MealPrepPhaseType phase;
  final String title;
  final String instruction;
  final List<String> sourceRecipeTitles;
  final int estimatedMinutes;
  final bool isCompleted;
  final String? chefTip;
  final List<String> relatedIngredients;

  MealPrepTask copyWith({
    String? id,
    MealPrepPhaseType? phase,
    String? title,
    String? instruction,
    List<String>? sourceRecipeTitles,
    int? estimatedMinutes,
    bool? isCompleted,
    String? chefTip,
    List<String>? relatedIngredients,
  }) {
    return MealPrepTask(
      id: id ?? this.id,
      phase: phase ?? this.phase,
      title: title ?? this.title,
      instruction: instruction ?? this.instruction,
      sourceRecipeTitles: sourceRecipeTitles ?? this.sourceRecipeTitles,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      isCompleted: isCompleted ?? this.isCompleted,
      chefTip: chefTip ?? this.chefTip,
      relatedIngredients: relatedIngredients ?? this.relatedIngredients,
    );
  }

  @override
  List<Object?> get props => [
        id,
        phase,
        title,
        instruction,
        sourceRecipeTitles,
        estimatedMinutes,
        isCompleted,
        chefTip,
        relatedIngredients,
      ];
}

class MealPrepStorageGuideline extends Equatable {
  const MealPrepStorageGuideline({
    required this.recipeTitle,
    required this.fridgeShelfLifeDays,
    required this.freezerShelfLifeMonths,
    required this.reheatInstructions,
    required this.containerTip,
  });

  final String recipeTitle;
  final int fridgeShelfLifeDays;
  final int freezerShelfLifeMonths;
  final String reheatInstructions;
  final String containerTip;

  @override
  List<Object?> get props => [
        recipeTitle,
        fridgeShelfLifeDays,
        freezerShelfLifeMonths,
        reheatInstructions,
        containerTip,
      ];
}

class MealPrepSession extends Equatable {
  const MealPrepSession({
    required this.id,
    required this.recipes,
    required this.tasks,
    required this.storageGuidelines,
    required this.totalEstimatedMinutes,
  });

  final String id;
  final List<MealPrepBatchRecipe> recipes;
  final List<MealPrepTask> tasks;
  final List<MealPrepStorageGuideline> storageGuidelines;
  final int totalEstimatedMinutes;

  List<MealPrepTask> getTasksForPhase(MealPrepPhaseType phase) {
    return tasks.where((t) => t.phase == phase).toList();
  }

  double get progressPercentage {
    if (tasks.isEmpty) return 0;
    final done = tasks.where((t) => t.isCompleted).length;
    return done / tasks.length;
  }

  @override
  List<Object?> get props => [
        id,
        recipes,
        tasks,
        storageGuidelines,
        totalEstimatedMinutes,
      ];
}
