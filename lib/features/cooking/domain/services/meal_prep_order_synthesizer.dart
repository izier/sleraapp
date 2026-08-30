import '../../../recipe/domain/entities/recipe.dart';
import '../entities/meal_prep_session.dart';

class MealPrepOrderSynthesizer {
  const MealPrepOrderSynthesizer._();

  static MealPrepSession synthesize({
    required List<Recipe> recipes,
    Map<String, int>? customTargetServings,
    int defaultBatchPortions = 4,
    bool isIndonesian = false,
  }) {
    if (recipes.isEmpty) {
      return const MealPrepSession(
        id: 'empty_session',
        recipes: [],
        tasks: [],
        storageGuidelines: [],
        totalEstimatedMinutes: 0,
      );
    }

    // 1. Build Scaled Batch Recipes
    final List<MealPrepBatchRecipe> batchRecipes = [];
    for (final recipe in recipes) {
      final baseServings = recipe.servings > 0 ? recipe.servings : 1;
      final target = customTargetServings?[recipe.id] ?? defaultBatchPortions;
      final multiplier = target / baseServings;

      final scaledIngredients = recipe.ingredients.map((ing) {
        final scaledQty = ing.quantity * multiplier;
        return ing.copyWith(quantity: scaledQty);
      }).toList();

      batchRecipes.add(
        MealPrepBatchRecipe(
          recipe: recipe,
          targetServings: target,
          multiplier: multiplier,
          scaledIngredients: scaledIngredients,
        ),
      );
    }

    // 2. Synthesize Tasks by Phase
    final List<MealPrepTask> tasks = [];
    var taskCounter = 1;

    // Phase 1: Shared Mise en Place
    final miseEnPlaceTasks = _synthesizeMiseEnPlace(batchRecipes, isIndonesian, () => 'task_${taskCounter++}');
    tasks.addAll(miseEnPlaceTasks);

    // Phase 2: Marinate & Protein Prep
    final marinateTasks = _synthesizeMarinating(batchRecipes, isIndonesian, () => 'task_${taskCounter++}');
    tasks.addAll(marinateTasks);

    // Phase 3: Long Cook & Oven Kickoff
    final longCookTasks = _synthesizeLongCook(batchRecipes, isIndonesian, () => 'task_${taskCounter++}');
    tasks.addAll(longCookTasks);

    // Phase 4: Active Stovetop Assembly
    final activeCookTasks = _synthesizeActiveCooking(batchRecipes, isIndonesian, () => 'task_${taskCounter++}');
    tasks.addAll(activeCookTasks);

    // Phase 5: Portion & Storage Guidelines
    final portionTasks = _synthesizePortioning(batchRecipes, isIndonesian, () => 'task_${taskCounter++}');
    tasks.addAll(portionTasks);

    // 3. Formulate Food Safety Storage Guidelines
    final storageGuidelines = _buildStorageGuidelines(batchRecipes, isIndonesian);

    final totalMinutes = tasks.fold<int>(0, (sum, t) => sum + t.estimatedMinutes);

    return MealPrepSession(
      id: 'session_${DateTime.now().millisecondsSinceEpoch}',
      recipes: batchRecipes,
      tasks: tasks,
      storageGuidelines: storageGuidelines,
      totalEstimatedMinutes: totalMinutes,
    );
  }

  static List<MealPrepTask> _synthesizeMiseEnPlace(
    List<MealPrepBatchRecipe> recipes,
    bool isIndonesian,
    String Function() nextId,
  ) {
    final List<MealPrepTask> tasks = [];

    // Group common aromatics across recipes
    final Map<String, List<({String recipeTitle, double qty, String unit})>> aromaticMap = {};

    final commonAromatics = [
      'garlic',
      'bawang putih',
      'shallot',
      'onion',
      'bawang merah',
      'bawang bombay',
      'ginger',
      'jahe',
      'chili',
      'cabai',
      'cabe',
      'scallion',
      'daun bawang',
      'carrot',
      'wortel',
    ];

    for (final batch in recipes) {
      for (final ing in batch.scaledIngredients) {
        final name = ing.name.toLowerCase();
        for (final aromatic in commonAromatics) {
          if (name.contains(aromatic)) {
            final key = aromatic;
            aromaticMap.putIfAbsent(key, () => []).add((
              recipeTitle: batch.recipe.title,
              qty: ing.quantity,
              unit: ing.unit,
            ));
            break;
          }
        }
      }
    }

    // Shared aromatic prep task
    if (aromaticMap.isNotEmpty) {
      final sharedSummary = aromaticMap.entries.map((e) {
        final totalQty = e.value.fold<double>(0, (sum, item) => sum + item.qty);
        final unit = e.value.first.unit;
        final displayQty = totalQty == totalQty.toInt() ? totalQty.toInt() : totalQty.toStringAsFixed(1);
        final name = _capitalize(e.key);
        return '$name ($displayQty $unit)';
      }).join(', ');

      final allTitles = recipes.map((r) => r.recipe.title).toSet().toList();

      tasks.add(
        MealPrepTask(
          id: nextId(),
          phase: MealPrepPhaseType.miseEnPlace,
          title: isIndonesian
              ? 'Potong Semua Bumbu Aromatik Sekaligus'
              : 'Consolidated Aromatics & Herb Chopping',
          instruction: isIndonesian
              ? 'Siapkan dan cincang semua bumbu aromatik di satu talenan: $sharedSummary. Bagi ke mangkuk kecil sesuai resep.'
              : 'Peel and chop all shared aromatics in one board session: $sharedSummary. Portion into separate prep bowls for each dish.',
          sourceRecipeTitles: allTitles,
          estimatedMinutes: 10,
          chefTip: isIndonesian
              ? 'Mencincang semua bawang di awal menghemat 50% waktu cuci talenan.'
              : 'Prepping all onions & garlic at once saves up to 50% of prep cleanup time.',
        ),
      );
    }

    // Recipe specific vegetable prep
    for (final batch in recipes) {
      final vegIngredients = batch.scaledIngredients.where((ing) {
        final n = ing.name.toLowerCase();
        return !commonAromatics.any((a) => n.contains(a)) &&
            !n.contains('chicken') &&
            !n.contains('beef') &&
            !n.contains('pork') &&
            !n.contains('fish') &&
            !n.contains('shrimp') &&
            !n.contains('oil') &&
            !n.contains('sauce') &&
            !n.contains('salt') &&
            !n.contains('sugar');
      }).toList();

      if (vegIngredients.isNotEmpty) {
        final vegNames = vegIngredients.map((v) => v.name).take(3).join(', ');
        tasks.add(
          MealPrepTask(
            id: nextId(),
            phase: MealPrepPhaseType.miseEnPlace,
            title: isIndonesian
                ? 'Potong Sayuran: ${batch.recipe.title}'
                : 'Prep Produce for ${batch.recipe.title}',
            instruction: isIndonesian
                ? 'Cuci, kupas, dan potong sayuran ($vegNames) sesuai ukuran saji.'
                : 'Wash, peel, and chop produce ($vegNames) to uniform bite-sized pieces.',
            sourceRecipeTitles: [batch.recipe.title],
            estimatedMinutes: 8,
          ),
        );
      }
    }

    return tasks;
  }

  static List<MealPrepTask> _synthesizeMarinating(
    List<MealPrepBatchRecipe> recipes,
    bool isIndonesian,
    String Function() nextId,
  ) {
    final List<MealPrepTask> tasks = [];

    for (final batch in recipes) {
      for (final step in batch.recipe.steps) {
        final text = step.instruction.toLowerCase();
        if (text.contains('marinate') ||
            text.contains('marinasi') ||
            text.contains('season') ||
            text.contains('lumuri') ||
            text.contains('bumbui') ||
            text.contains('rendam')) {
          tasks.add(
            MealPrepTask(
              id: nextId(),
              phase: MealPrepPhaseType.marinateAndSeason,
              title: isIndonesian
                  ? 'Marinasi Protein: ${batch.recipe.title}'
                  : 'Season / Marinate: ${batch.recipe.title}',
              instruction: step.instruction,
              sourceRecipeTitles: [batch.recipe.title],
              estimatedMinutes: 5,
              chefTip: isIndonesian
                  ? 'Biarkan protein terendam bumbu selagi memulai langkah masak lainnya.'
                  : 'Let proteins rest in marinade while starting long-cook tasks.',
            ),
          );
        }
      }
    }

    return tasks;
  }

  static List<MealPrepTask> _synthesizeLongCook(
    List<MealPrepBatchRecipe> recipes,
    bool isIndonesian,
    String Function() nextId,
  ) {
    final List<MealPrepTask> tasks = [];

    for (final batch in recipes) {
      for (final step in batch.recipe.steps) {
        final text = step.instruction.toLowerCase();
        final isLongCook = text.contains('bake') ||
            text.contains('roast') ||
            text.contains('oven') ||
            text.contains('panggang') ||
            text.contains('preheat') ||
            text.contains('panaskan oven') ||
            text.contains('simmer for') ||
            text.contains('rebus') ||
            text.contains('ungkep') ||
            text.contains('slow cook') ||
            (step.timers.isNotEmpty && step.timers.first >= 900); // 15+ mins

        if (isLongCook) {
          final timerSeconds = step.timers.isNotEmpty ? step.timers.first : null;
          tasks.add(
            MealPrepTask(
              id: nextId(),
              phase: MealPrepPhaseType.longCookKickoff,
              title: isIndonesian
                  ? 'Mulai Masak Oven / Rebus: ${batch.recipe.title}'
                  : 'Start Oven / Simmer: ${batch.recipe.title}',
              instruction: step.instruction,
              sourceRecipeTitles: [batch.recipe.title],
              estimatedMinutes: (timerSeconds != null ? (timerSeconds / 60).round() : 25),
              chefTip: isIndonesian
                  ? 'Nyalakan proses ini terlebih dahulu agar matang bersamaan dengan masakan cepat.'
                  : 'Get this into the oven or pot first so it cooks hands-free while you do stovetop tasks.',
            ),
          );
        }
      }
    }

    return tasks;
  }

  static List<MealPrepTask> _synthesizeActiveCooking(
    List<MealPrepBatchRecipe> recipes,
    bool isIndonesian,
    String Function() nextId,
  ) {
    final List<MealPrepTask> tasks = [];

    for (final batch in recipes) {
      for (final step in batch.recipe.steps) {
        final text = step.instruction.toLowerCase();
        final isLong = text.contains('bake') ||
            text.contains('roast') ||
            text.contains('oven') ||
            text.contains('panggang') ||
            (step.timers.isNotEmpty && step.timers.first >= 900);

        final isMarinate = text.contains('marinate') ||
            text.contains('marinasi') ||
            text.contains('rendam');

        if (!isLong && !isMarinate) {
          tasks.add(
            MealPrepTask(
              id: nextId(),
              phase: MealPrepPhaseType.activeCooking,
              title: isIndonesian
                  ? 'Masak: ${batch.recipe.title} (Langkah ${step.index + 1})'
                  : 'Cook: ${batch.recipe.title} (Step ${step.index + 1})',
              instruction: step.instruction,
              sourceRecipeTitles: [batch.recipe.title],
              estimatedMinutes: 10,
            ),
          );
        }
      }
    }

    return tasks;
  }

  static List<MealPrepTask> _synthesizePortioning(
    List<MealPrepBatchRecipe> recipes,
    bool isIndonesian,
    String Function() nextId,
  ) {
    final List<MealPrepTask> tasks = [];
    final totalContainers = recipes.fold<int>(0, (sum, b) => sum + b.targetServings);

    tasks.add(
      MealPrepTask(
        id: nextId(),
        phase: MealPrepPhaseType.portionAndStore,
        title: isIndonesian
            ? 'Dinginkan Masakan Sebelum Menutup Wadah'
            : 'Cool Down Before Sealing Containers',
        instruction: isIndonesian
            ? 'Biarkan semua makanan mencapai suhu ruang (15-20 menit) sebelum menutup rapat wadah makan untuk mencegah kondensasi dan basi.'
            : 'Allow cooked dishes to cool to room temperature before sealing lids. Hot steam creates condensation that makes preps soggy and spoils faster.',
        sourceRecipeTitles: recipes.map((r) => r.recipe.title).toList(),
        estimatedMinutes: 5,
        chefTip: isIndonesian
            ? 'Gunakan wadah kaca kedap udara atau bento box bersekat.'
            : 'Use airtight glass meal prep containers or compartment trays.',
      ),
    );

    tasks.add(
      MealPrepTask(
        id: nextId(),
        phase: MealPrepPhaseType.portionAndStore,
        title: isIndonesian
            ? 'Bagi ke $totalContainers Wadah Porsi Mingguan'
            : 'Divide into $totalContainers Meal Prep Containers',
        instruction: isIndonesian
            ? 'Bagi karbohidrat, protein, dan sayuran secara merata ke dalam kotak makan. Beri label tanggal masak.'
            : 'Evenly distribute carbs, proteins, and veggies into your meal prep containers. Add date labels on lids.',
        sourceRecipeTitles: recipes.map((r) => r.recipe.title).toList(),
        estimatedMinutes: 10,
      ),
    );

    return tasks;
  }

  static List<MealPrepStorageGuideline> _buildStorageGuidelines(
    List<MealPrepBatchRecipe> recipes,
    bool isIndonesian,
  ) {
    final List<MealPrepStorageGuideline> guidelines = [];

    for (final batch in recipes) {
      final title = batch.recipe.title;
      final text = title.toLowerCase();

      var fridgeDays = 4;
      var freezerMonths = 3;
      String reheat;
      String container;

      if (text.contains('salad') || text.contains('sayur mentah') || text.contains('fresh')) {
        fridgeDays = 3;
        freezerMonths = 0;
        reheat = isIndonesian ? 'Sajikan dingin. Simpan saus/dressing terpisah.' : 'Serve chilled. Keep dressing in a separate small container.';
        container = isIndonesian ? 'Wadah kedap udara dengan alas tisu dapur kering.' : 'Airtight container lined with a dry paper towel.';
      } else if (text.contains('soup') || text.contains('stew') || text.contains('curry') || text.contains('rendang') || text.contains('soto')) {
        fridgeDays = 5;
        freezerMonths = 4;
        reheat = isIndonesian ? 'Hangatkan di panci dengan api sedang atau microwave 2-3 menit.' : 'Reheat in a saucepan on medium heat or microwave for 2-3 minutes until bubbling.';
        container = isIndonesian ? 'Wadah tahan panas atau freezer-safe glass jar.' : 'Heat-resistant glass container or freezer-safe tub.';
      } else if (text.contains('rice') || text.contains('nasi') || text.contains('quinoa') || text.contains('grain')) {
        fridgeDays = 4;
        freezerMonths = 2;
        reheat = isIndonesian ? 'Percikkan 1 sdm air lalu microwave 90 detik tertutup rapat.' : 'Sprinkle 1 tbsp water over rice and microwave covered for 90 seconds.';
        container = isIndonesian ? 'Wadah bersekat rapat.' : 'Airtight bento compartment.';
      } else {
        fridgeDays = 4;
        freezerMonths = 3;
        reheat = isIndonesian ? 'Microwave 2 menit atau tumis sebentar di wajan panas.' : 'Microwave for 2 minutes covered, or flash-sear in a hot skillet.';
        container = isIndonesian ? 'Kotak makan kedap udara.' : 'Airtight meal prep container.';
      }

      guidelines.add(
        MealPrepStorageGuideline(
          recipeTitle: title,
          fridgeShelfLifeDays: fridgeDays,
          freezerShelfLifeMonths: freezerMonths,
          reheatInstructions: reheat,
          containerTip: container,
        ),
      );
    }

    return guidelines;
  }

  static String _capitalize(String s) {
    if (s.isEmpty) return s;
    return s[0].toUpperCase() + s.substring(1);
  }
}
