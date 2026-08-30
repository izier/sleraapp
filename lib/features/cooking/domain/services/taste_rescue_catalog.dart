import '../entities/taste_rescue_item.dart';

class TasteRescueCatalog {
  const TasteRescueCatalog._();

  static List<TasteRescueCategory> getCategories({bool isIndonesian = false}) {
    if (isIndonesian) {
      return _indonesianCategories;
    }
    return _englishCategories;
  }

  static TasteRescueCategory? getCategoryForProblem(
    TasteRescueProblem problem, {
    bool isIndonesian = false,
  }) {
    final categories = getCategories(isIndonesian: isIndonesian);
    for (final cat in categories) {
      if (cat.problem == problem) return cat;
    }
    return null;
  }

  static TasteRescueProblem? detectProblemFromVoiceQuery(String query) {
    final lower = query.toLowerCase();

    if (lower.contains('salty') ||
        lower.contains('asin') ||
        lower.contains('keasinan')) {
      return TasteRescueProblem.tooSalty;
    }
    if (lower.contains('spicy') ||
        lower.contains('pedas') ||
        lower.contains('hot') ||
        lower.contains('kepedasan')) {
      return TasteRescueProblem.tooSpicy;
    }
    if (lower.contains('sweet') ||
        lower.contains('manis') ||
        lower.contains('kemanisan')) {
      return TasteRescueProblem.tooSweet;
    }
    if (lower.contains('sour') ||
        lower.contains('asam') ||
        lower.contains('kecut') ||
        lower.contains('acidic')) {
      return TasteRescueProblem.tooSour;
    }
    if (lower.contains('bitter') ||
        lower.contains('pahit') ||
        lower.contains('kepahitan')) {
      return TasteRescueProblem.tooBitter;
    }
    if (lower.contains('runny') ||
        lower.contains('watery') ||
        lower.contains('encer') ||
        lower.contains('cair') ||
        lower.contains('thin')) {
      return TasteRescueProblem.sauceTooRunny;
    }
    if (lower.contains('thick') ||
        lower.contains('kental') ||
        lower.contains('gluggy') ||
        lower.contains('overcooked sauce')) {
      return TasteRescueProblem.sauceTooThick;
    }
    if (lower.contains('burnt') ||
        lower.contains('gosong') ||
        lower.contains('scorched') ||
        lower.contains('hangus')) {
      return TasteRescueProblem.burntBottom;
    }
    if (lower.contains('dry meat') ||
        lower.contains('overcooked meat') ||
        (lower.contains('dry') && lower.contains('meat')) ||
        lower.contains('daging kering') ||
        lower.contains('daging alot') ||
        lower.contains('tough meat') ||
        (lower.contains('alot') && lower.contains('daging'))) {
      return TasteRescueProblem.dryMeat;
    }
    if (lower.contains('oily') ||
        lower.contains('greasy') ||
        lower.contains('berminyak') ||
        lower.contains('minyak')) {
      return TasteRescueProblem.tooOily;
    }

    return null;
  }

  static const List<TasteRescueCategory> _englishCategories = [
    TasteRescueCategory(
      problem: TasteRescueProblem.tooSalty,
      label: 'Too Salty',
      subtitle: 'Dilute, counterbalance with acid, starch, or fat',
      emoji: '🧂',
      solutions: [
        TasteRescueSolution(
          id: 'salty_acid',
          title: 'Add Fresh Acid (Lemon or Vinegar)',
          mechanism:
              'Acid distracts taste buds and cuts the perceived intensity of sodium without watering down the dish.',
          actionInstruction:
              'Squeeze 1/2 tsp of lemon juice, lime juice, or rice vinegar. Stir well, simmer for 1 minute, and taste again.',
          requiredPantrySlugs: ['lemon', 'lime', 'lemon_juice', 'vinegar', 'cider_vinegar', 'rice_vinegar'],
          badgeText: 'Quickest Fix',
        ),
        TasteRescueSolution(
          id: 'salty_starch',
          title: 'Add Starch / Raw Potato Chunk',
          mechanism:
              'Starches absorb sodium-heavy liquid. A raw peeled potato simmered for 10 minutes acts as a salt sponge.',
          actionInstruction:
              'Drop a peeled, quartered raw potato into the simmering stew. Discard the potato before serving.',
          requiredPantrySlugs: ['potato', 'rice', 'pasta'],
          badgeText: 'For Soups & Curries',
        ),
        TasteRescueSolution(
          id: 'salty_fat_dairy',
          title: 'Mellow with Fat or Dairy',
          mechanism:
              'Fats coat the tongue, softening the sharp edges of excessive salt.',
          actionInstruction:
              'Stir in 1-2 tbsp of unsalted butter, heavy cream, plain yogurt, or coconut milk.',
          requiredPantrySlugs: ['butter', 'heavy_cream', 'yogurt', 'coconut_milk', 'sour_cream'],
          badgeText: 'For Creamy Dishes',
        ),
        TasteRescueSolution(
          id: 'salty_bulk_dilution',
          title: 'Bulk Dilution (Unsalted Liquid / Veggies)',
          mechanism:
              'Increasing volume naturally reduces salt concentration by volume.',
          actionInstruction:
              'Add 1/4 cup unsalted broth, water, or extra diced unseasoned vegetables (tomatoes, zucchini, onions).',
          requiredPantrySlugs: ['broth', 'chicken_broth', 'vegetable_broth', 'water', 'tomato'],
          badgeText: 'Safe Standard',
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.tooSpicy,
      label: 'Too Spicy / Hot',
      subtitle: 'Neutralize capsaicin with fat, sweetness, or acid',
      emoji: '🌶️',
      solutions: [
        TasteRescueSolution(
          id: 'spicy_dairy',
          title: 'Add Dairy or Casein Proteins',
          mechanism:
              'Casein protein binds to capsaicin molecules and washes them off your taste receptors.',
          actionInstruction:
              'Swirl in 2-3 tbsp of plain yogurt, sour cream, milk, or grated cheese.',
          requiredPantrySlugs: ['yogurt', 'milk', 'sour_cream', 'cheese', 'heavy_cream'],
          badgeText: 'Chef #1 Pick',
        ),
        TasteRescueSolution(
          id: 'spicy_sweetness',
          title: 'Balance with Sugar or Honey',
          mechanism:
              'Sweetness masks heat receptors on the tongue, creating a harmonious sweet-spicy balance.',
          actionInstruction:
              'Add 1/2 tsp of brown sugar, granulated sugar, or honey. Stir thoroughly.',
          requiredPantrySlugs: ['sugar', 'brown_sugar', 'honey', 'maple_syrup', 'palm_sugar'],
          badgeText: 'Sweet Balance',
        ),
        TasteRescueSolution(
          id: 'spicy_nut_butter',
          title: 'Whisk in Nut Butter or Coconut Milk',
          mechanism:
              'High fat content dissolves capsaicin, while adding rich depth.',
          actionInstruction:
              'Whisk in 1 tbsp of smooth peanut butter, tahini, or 1/4 cup coconut milk/cream.',
          requiredPantrySlugs: ['peanut_butter', 'coconut_milk', 'coconut_cream', 'tahini'],
          badgeText: 'For Asian & Curries',
        ),
        TasteRescueSolution(
          id: 'spicy_acid_citrus',
          title: 'Add Citrus or Vinegar',
          mechanism:
              'The sharp pH contrast balances capsaicin heat without adding sweetness.',
          actionInstruction:
              'Add 1 tsp fresh lime or lemon juice.',
          requiredPantrySlugs: ['lime', 'lemon', 'vinegar'],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.tooSweet,
      label: 'Too Sweet',
      subtitle: 'Counter with acid, bitter notes, or salt',
      emoji: '🍯',
      solutions: [
        TasteRescueSolution(
          id: 'sweet_acid',
          title: 'Add Lemon Juice or Vinegar',
          mechanism:
              'Acid directly cuts through cloying sugar profiles, restoring freshness.',
          actionInstruction:
              'Add 1 tsp of apple cider vinegar, white wine vinegar, or fresh lemon juice at a time.',
          requiredPantrySlugs: ['lemon', 'vinegar', 'apple_cider_vinegar', 'lime'],
          badgeText: 'Best Result',
        ),
        TasteRescueSolution(
          id: 'sweet_salt_spice',
          title: 'Add Salt & Sharp Spices',
          mechanism:
              'Salt curbs overt sweetness; chili or black pepper shifts the focus to warmth.',
          actionInstruction:
              'Add a pinch of salt and a dash of cayenne, chili flakes, or cracked black pepper.',
          requiredPantrySlugs: ['salt', 'black_pepper', 'chili_flakes', 'cayenne_pepper'],
        ),
        TasteRescueSolution(
          id: 'sweet_bitter_greens',
          title: 'Add Bitter Greens or Citrus Zest',
          mechanism:
              'Bitterness is the natural sensory antagonist to sweet flavors.',
          actionInstruction:
              'Fold in baby spinach, arugula, fresh herbs, or finely grated lemon/lime zest.',
          requiredPantrySlugs: ['spinach', 'parsley', 'lemon_zest'],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.tooSour,
      label: 'Too Sour / Acidic',
      subtitle: 'Neutralize pH with baking soda or buffer with fat/sweet',
      emoji: '🍋',
      solutions: [
        TasteRescueSolution(
          id: 'sour_baking_soda',
          title: 'Chemical Neutralization (Pinch of Baking Soda)',
          mechanism:
              'Baking soda (alkaline) reacts with acid to neutralize excess hydrogen ions without masking.',
          actionInstruction:
              'Add a tiny pinch (1/8 tsp) of baking soda. It will foam slightly. Stir and taste before adding more.',
          requiredPantrySlugs: ['baking_soda'],
          badgeText: 'Food Chemistry Fix',
        ),
        TasteRescueSolution(
          id: 'sour_sweet_buffer',
          title: 'Add Sugar or Caramelized Onions',
          mechanism:
              'Sweetness balances acidity on the palate, creating roundness.',
          actionInstruction:
              'Stir in 1/2 tsp sugar, honey, or a splash of sweet soy sauce.',
          requiredPantrySlugs: ['sugar', 'honey', 'sweet_soy_sauce'],
        ),
        TasteRescueSolution(
          id: 'sour_butter_cream',
          title: 'Emulsify with Cold Butter or Cream',
          mechanism:
              'Dairy fats round off harsh acid peaks into a smooth velvety finish.',
          actionInstruction:
              'Whisk in 1-2 tbsp cold unsalted butter right before turning off the heat.',
          requiredPantrySlugs: ['butter', 'heavy_cream'],
          badgeText: 'For Tomato Sauces',
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.tooBitter,
      label: 'Too Bitter',
      subtitle: 'Suppress bitter receptors with salt, fat, and sweet',
      emoji: '☕',
      solutions: [
        TasteRescueSolution(
          id: 'bitter_salt',
          title: 'Add a Pinch of Salt',
          mechanism:
              'Sodium ions selectively block bitter receptors on human tastebuds.',
          actionInstruction:
              'Sprinkle 1/4 tsp salt. Wait 30 seconds for it to dissolve completely, then sample.',
          requiredPantrySlugs: ['salt'],
          badgeText: 'Proven Science',
        ),
        TasteRescueSolution(
          id: 'bitter_fat_dairy',
          title: 'Mellow with Oil, Butter, or Cream',
          mechanism:
              'Fats bind to polyphenols and bitter compounds, smoothing mouthfeel.',
          actionInstruction:
              'Drizzle olive oil, stir in a pat of butter, or add a spoon of heavy cream/coconut cream.',
          requiredPantrySlugs: ['olive_oil', 'butter', 'coconut_cream'],
        ),
        TasteRescueSolution(
          id: 'bitter_sweet_acid',
          title: 'Pair with Sweetness & Citrus',
          mechanism:
              'A duo of sweet and sour overwhelms bitter notes into an appetizing agrodolce profile.',
          actionInstruction:
              'Add 1/2 tsp honey and 1/2 tsp lemon juice.',
          requiredPantrySlugs: ['honey', 'lemon'],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.sauceTooRunny,
      label: 'Sauce Too Runny / Watery',
      subtitle: 'Thicken with slurry, reduction, or emulsion',
      emoji: '🥣',
      solutions: [
        TasteRescueSolution(
          id: 'runny_cornstarch_slurry',
          title: 'Cornstarch / Starch Slurry',
          mechanism:
              'Gelatinizes liquid rapidly into a glossy, thick consistency without altering flavor.',
          actionInstruction:
              'Mix 1 tbsp cornstarch with 1 tbsp cold water. Pour slowly into simmering sauce while whisking vigorously for 1 minute.',
          requiredPantrySlugs: ['cornstarch', 'tapioca_starch', 'potato_starch', 'flour'],
          badgeText: 'Fastest 60-Sec Fix',
        ),
        TasteRescueSolution(
          id: 'runny_simmer_reduction',
          title: 'Uncovered Simmer Reduction',
          mechanism:
              'Evaporates excess water, naturally concentrating flavors and viscosity.',
          actionInstruction:
              'Remove the lid, turn heat to medium-low, and let it bubble gently for 5-10 minutes, stirring occasionally.',
          requiredPantrySlugs: [],
          badgeText: 'Pure Flavor',
        ),
        TasteRescueSolution(
          id: 'runny_cold_butter',
          title: 'Mount with Cold Butter (Monter au Beurre)',
          mechanism:
              'Cold butter emulsifies with hot liquid, creating a thick, restaurant-quality gloss.',
          actionInstruction:
              'Cut 2 tbsp cold butter into cubes. Turn off heat and vigorously whisk cubes in one by one.',
          requiredPantrySlugs: ['butter'],
          badgeText: 'French Technique',
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.sauceTooThick,
      label: 'Sauce Too Thick / Gluggy',
      subtitle: 'Whisk in warm liquid in small increments',
      emoji: '🍯',
      solutions: [
        TasteRescueSolution(
          id: 'thick_warm_broth',
          title: 'Whisk in Warm Broth or Water',
          mechanism:
              'Gradual hydration restores the fluid matrix without breaking emulsions.',
          actionInstruction:
              'Splash in 2 tbsp warm broth or pasta water at a time over low heat, whisking until smooth.',
          requiredPantrySlugs: ['broth', 'chicken_broth', 'water'],
          badgeText: 'Standard Fix',
        ),
        TasteRescueSolution(
          id: 'thick_milk_cream',
          title: 'Loosen with Milk or Cream',
          mechanism:
              'Adds liquid while preserving richness in creamy or cheesy sauces.',
          actionInstruction:
              'Add 2 tbsp warm milk or cream, stirring gently over gentle heat.',
          requiredPantrySlugs: ['milk', 'heavy_cream', 'coconut_milk'],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.burntBottom,
      label: 'Burnt Bottom / Scorched Pot',
      subtitle: 'Save the top layer without transferring the acrid smoke',
      emoji: '🔥',
      solutions: [
        TasteRescueSolution(
          id: 'burnt_transfer_pot',
          title: 'CRITICAL: Transfer to a Clean Pot (Do NOT Scrape)',
          mechanism:
              'The burnt carbon is trapped on the bottom. Scraping disperses bitter acrid particles into the entire dish.',
          actionInstruction:
              'Immediately turn off heat. Without scraping the bottom, gently ladle the top unburned portion into a clean pot.',
          requiredPantrySlugs: [],
          badgeText: 'Step #1 MUST DO',
        ),
        TasteRescueSolution(
          id: 'burnt_smoke_masker',
          title: 'Add Potato, Peanut Butter, or Sweet Soy',
          mechanism:
              'Absorbs residual smoke aromatics and adds roasted sweet notes that harmonize with slight char.',
          actionInstruction:
              'In the new pot, stir in 1 tbsp peanut butter or sweet soy sauce (for Asian dishes) or a pinch of smoked paprika.',
          requiredPantrySlugs: ['peanut_butter', 'sweet_soy_sauce', 'smoked_paprika'],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.dryMeat,
      label: 'Meat Overcooked / Dry',
      subtitle: 'Re-hydrate with seasoned liquid, fats, or transform dish',
      emoji: '🥩',
      solutions: [
        TasteRescueSolution(
          id: 'dry_shred_sauce',
          title: 'Shred & Simmer in Warm Sauce',
          mechanism:
              'Shredding exposes the dry muscle fibers to liquid absorption by capillary action.',
          actionInstruction:
              'Shred meat with two forks. Toss with 1/4 cup warm broth, BBQ sauce, curry sauce, or gravy for 3 minutes.',
          requiredPantrySlugs: ['broth', 'bbq_sauce', 'soy_sauce'],
          badgeText: 'Best Recovery',
        ),
        TasteRescueSolution(
          id: 'dry_butter_rest',
          title: 'Slice Thin & Drizzle with Compound Butter',
          mechanism:
              'Fats lubricate the dry texture, making every bite succulent.',
          actionInstruction:
              'Slice against the grain as thin as possible. Melt 1 tbsp garlic butter over the hot slices.',
          requiredPantrySlugs: ['butter', 'garlic', 'olive_oil'],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.tooOily,
      label: 'Too Oily / Greasy',
      subtitle: 'Skim floating fats with ice or starch absorbent',
      emoji: '💧',
      solutions: [
        TasteRescueSolution(
          id: 'oily_ice_cube_skimming',
          title: 'Ice Cube Skimming (Thermal Shock)',
          mechanism:
              'Liquid fat instantly solidifies when contacting cold ice, sticking to the ice cube or cold metal ladle.',
          actionInstruction:
              'Fill a metal ladle with ice cubes and skim the surface of the soup/curry. The oil will freeze to the bottom of the ladle. Wipe off with a paper towel.',
          requiredPantrySlugs: [],
          badgeText: 'Genius Kitchen Hack',
        ),
        TasteRescueSolution(
          id: 'oily_bread_crust',
          title: 'Stale Bread / Paper Towel Blot',
          mechanism:
              'Porous bread crust acts as a wick that absorbs floating surface grease.',
          actionInstruction:
              'Lay a slice of bread or a paper towel gently across the surface for 3 seconds, then lift and discard.',
          requiredPantrySlugs: ['bread'],
        ),
        TasteRescueSolution(
          id: 'oily_acid_counter',
          title: 'Cut Grease with Lemon or Vinegar',
          mechanism:
              'Acids emulsify and break up fat droplets, eliminating the greasy mouthfeel.',
          actionInstruction:
              'Add 1 tsp fresh lemon juice or rice vinegar and stir thoroughly.',
          requiredPantrySlugs: ['lemon', 'vinegar', 'lime'],
        ),
      ],
    ),
  ];

  static const List<TasteRescueCategory> _indonesianCategories = [
    TasteRescueCategory(
      problem: TasteRescueProblem.tooSalty,
      label: 'Terlalu Asin',
      subtitle: 'Netralkan dengan asam, kentang/pati, atau santan/lemak',
      emoji: '🧂',
      solutions: [
        TasteRescueSolution(
          id: 'id_salty_acid',
          title: 'Tambahkan Jeruk Nipis atau Cuka',
          mechanism:
              'Rasa asam memotong ketajaman natrium di lidah tanpa membuat masakan hambar.',
          actionInstruction:
              'Peras 1/2 sdt air jeruk nipis, lemon, atau cuka masak. Aduk rata dan cicipi.',
          requiredPantrySlugs: ['lime', 'lemon', 'vinegar', 'jeruk_nipis'],
          badgeText: 'Paling Cepat',
        ),
        TasteRescueSolution(
          id: 'id_salty_potato',
          title: 'Masukkan Potongan Kentang Mentah',
          mechanism:
              'Pati kentang bertindak seperti spons yang menyerap kelebihan garam dalam kuah.',
          actionInstruction:
              'Kupas dan potong kentang mentah, masukkan ke dalam kuah selama 10 menit. Angkat sebelum disajikan.',
          requiredPantrySlugs: ['potato', 'kentang'],
          badgeText: 'Cocok Untuk Sup & Soto',
        ),
        TasteRescueSolution(
          id: 'id_salty_santan',
          title: 'Tambahkan Santan / Margarin / Gula Sedikit',
          mechanism:
              'Lemak santan melapisi lidah dan melembutkan rasa asin yang menusuk.',
          actionInstruction:
              'Tambahkan 2-3 sdm santan cair atau sedikit gula merah/gula pasir.',
          requiredPantrySlugs: ['coconut_milk', 'santan', 'sugar', 'palm_sugar'],
          badgeText: 'Untuk Gulai & Kari',
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.tooSpicy,
      label: 'Terlalu Pedas',
      subtitle: 'Redakan capsaicin dengan santan, susu, gula, atau kacang',
      emoji: '🌶️',
      solutions: [
        TasteRescueSolution(
          id: 'id_spicy_santan_dairy',
          title: 'Tambahkan Santan, Susu, atau Mentega',
          mechanism:
              'Lemak melarutkan capsaicin cabai dan melepaskannya dari reseptor lidah.',
          actionInstruction:
              'Tuangkan 3-4 sdm santan atau susu cair, lalu aduk hingga menyatu.',
          requiredPantrySlugs: ['coconut_milk', 'santan', 'milk', 'butter'],
          badgeText: 'Paling Ampuh',
        ),
        TasteRescueSolution(
          id: 'id_spicy_gula',
          title: 'Tambahkan Gula Merah / Kecap Manis',
          mechanism:
              'Rasa manis mengimbangi sensasi pedas sehingga tercipta rasa gurih manis pedas yang seimbang.',
          actionInstruction:
              'Tambahkan 1/2 sdt gula pasir, gula jawa, atau 1 sdm kecap manis.',
          requiredPantrySlugs: ['sugar', 'palm_sugar', 'sweet_soy_sauce', 'kecap_manis'],
        ),
        TasteRescueSolution(
          id: 'id_spicy_asam',
          title: 'Beri Perasan Jeruk Limau / Nipis',
          mechanism:
              'Keasaman segar memecah dominasi pedas cabai.',
          actionInstruction:
              'Beri 1 sdt perasan jeruk limau atau jeruk nipis.',
          requiredPantrySlugs: ['lime', 'jeruk_nipis', 'jeruk_limau'],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.tooSweet,
      label: 'Terlalu Manis',
      subtitle: 'Imbangi dengan asam, garam, atau cabai',
      emoji: '🍯',
      solutions: [
        TasteRescueSolution(
          id: 'id_sweet_asam',
          title: 'Tambahkan Air Asam Jawa atau Jeruk Nipis',
          mechanism:
              'Asam langsung memotong rasa manis yang berlebihan sehingga masakan kembali segar.',
          actionInstruction:
              'Larutkan 1 sdt asam jawa dengan sedikit air hangat, lalu tuang ke masakan.',
          requiredPantrySlugs: ['tamarind', 'asam_jawa', 'lime', 'lemon'],
          badgeText: 'Solusi Tradisional',
        ),
        TasteRescueSolution(
          id: 'id_sweet_garam_pedas',
          title: 'Beri Garam & Sedikit Cabai',
          mechanism:
              'Kombinasi gurih asin dan pedas mengalihkan lidah dari rasa manis berlebih.',
          actionInstruction:
              'Beri 1/4 sdt garam dan irisan cabai atau merica bubuk.',
          requiredPantrySlugs: ['salt', 'chili', 'pepper'],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.tooSour,
      label: 'Terlalu Asam / Kecut',
      subtitle: 'Netralkan dengan sejumput baking soda atau gula/lemak',
      emoji: '🍋',
      solutions: [
        TasteRescueSolution(
          id: 'id_sour_baking_soda',
          title: 'Beri Sejumput Soda Kue (Baking Soda)',
          mechanism:
              'Soda kue bersifat basa yang langsung menetralkan asam pada kuah tanpa mengubah rasa dasar.',
          actionInstruction:
              'Tambahkan seujung sendok teh (sejumput kecil) baking soda. Aduk rata dan rasakan perubahannya.',
          requiredPantrySlugs: ['baking_soda', 'soda_kue'],
          badgeText: 'Trik Kimia Dapur',
        ),
        TasteRescueSolution(
          id: 'id_sour_gula',
          title: 'Imbangi dengan Gula atau Kecap Manis',
          mechanism:
              'Gula membulatkan profil rasa asam tajam menjadi asam manis segar.',
          actionInstruction:
              'Tambahkan 1/2 sdt gula pasir atau gula merah.',
          requiredPantrySlugs: ['sugar', 'palm_sugar'],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.sauceTooRunny,
      label: 'Kuah / Saus Terlalu Encer',
      subtitle: 'Kentalkan dengan larutan maizena/tapioka atau reduksi',
      emoji: '🥣',
      solutions: [
        TasteRescueSolution(
          id: 'id_runny_maizena',
          title: 'Larutan Maizena atau Tepung Tapioka',
          mechanism:
              'Pati mengikat molekul air dengan cepat saat terkena panas, menghasilkan kuah kental berkilau.',
          actionInstruction:
              'Campur 1 sdm maizena/tapioka dengan 1 sdm air dingin. Tuang perlahan ke kuah yang mendidih sambil diaduk cepat selama 1 menit.',
          requiredPantrySlugs: ['cornstarch', 'maizena', 'tapioca_starch', 'tapioka'],
          badgeText: 'Paling Praktis',
        ),
        TasteRescueSolution(
          id: 'id_runny_reduksi',
          title: 'Buka Tutup Wajan & Rebus dengan Api Sedang',
          mechanism:
              'Penguapan air secara alami akan memadatkan kuah dan memperkaya rasa bumbu.',
          actionInstruction:
              'Masak tanpa tutup selama 5-10 menit hingga kuah menyusut ke kekentalan yang diinginkan.',
          requiredPantrySlugs: [],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.sauceTooThick,
      label: 'Kuah Terlalu Kental',
      subtitle: 'Encerkan perlahan dengan air hangat atau kaldu',
      emoji: '🍯',
      solutions: [
        TasteRescueSolution(
          id: 'id_thick_kaldu',
          title: 'Tambahkan Air Kaldu Hangat atau Air Matang',
          mechanism:
              'Penambahan cairan secara bertahap menjaga emulsi bumbu tetap lembut dan tidak pecah.',
          actionInstruction:
              'Tuang 3-4 sdm air hangat atau kaldu sedikit demi sedikit di atas api kecil sambil diaduk perlahan.',
          requiredPantrySlugs: ['broth', 'water', 'air'],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.burntBottom,
      label: 'Bawah Panci Gosong / Hangus',
      subtitle: 'Pindahkan bagian atas tanpa mengeruk kerak gosong',
      emoji: '🔥',
      solutions: [
        TasteRescueSolution(
          id: 'id_burnt_pindah',
          title: 'PENTING: Pindahkan ke Panci Bersih (Jangan Keruk Dasar)',
          mechanism:
              'Kerak gosong melekat di dasar. Mengeruknya akan menyebarkan rasa pahit gosong ke seluruh masakan.',
          actionInstruction:
              'Matikan api segera. Ambil bagian atas yang belum terkena gosong dengan sendok sayur ke panci baru.',
          requiredPantrySlugs: [],
          badgeText: 'Langkah Wajib',
        ),
        TasteRescueSolution(
          id: 'id_burnt_kecap_bumbu',
          title: 'Tambahkan Kecap Manis atau Sedikit Santan',
          mechanism:
              'Menyamarkan aroma asap pada masakan di panci baru.',
          actionInstruction:
              'Di panci baru, tambahkan 1 sdm kecap manis atau santan encer.',
          requiredPantrySlugs: ['sweet_soy_sauce', 'coconut_milk'],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.dryMeat,
      label: 'Daging Alot / Kering',
      subtitle: 'Suwir dan lumuri kuah bumbu atau iris tipis',
      emoji: '🥩',
      solutions: [
        TasteRescueSolution(
          id: 'id_dry_suwir',
          title: 'Suwir Daging & Lumuri Kuah Bumbu',
          mechanism:
              'Serat daging yang disuwir akan menyerap cairan kuah dengan cepat.',
          actionInstruction:
              'Suwir daging dengan dua garpu, lalu tumis/rendam kembali ke dalam kuah bumbu selama 3 menit.',
          requiredPantrySlugs: ['broth', 'soy_sauce'],
          badgeText: 'Paling Efektif',
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.tooOily,
      label: 'Terlalu Berminyak',
      subtitle: 'Angkat minyak dengan es batu atau potongan roti',
      emoji: '💧',
      solutions: [
        TasteRescueSolution(
          id: 'id_oily_es_batu',
          title: 'Trik Sendok Sayur Berisi Es Batu',
          mechanism:
              'Minyak panas akan langsung membeku dan menempel pada bagian bawah sendok logam yang dingin.',
          actionInstruction:
              'Isi sendok sayur logam dengan es batu, lalu sentuhkan bagian bawah sendok ke permukaan kuah berminyak. Minyak akan membeku menempel di sendok; lap dengan tisu.',
          requiredPantrySlugs: [],
          badgeText: 'Trik Ajaib Dapur',
        ),
        TasteRescueSolution(
          id: 'id_oily_jeruk_nipis',
          title: 'Beri Perasan Jeruk Nipis',
          mechanism:
              'Asam membantu memecah partikel minyak sehingga tidak terasa enek di tenggorokan.',
          actionInstruction:
              'Tambahkan 1 sdt perasan jeruk nipis ke dalam kuah.',
          requiredPantrySlugs: ['lime', 'jeruk_nipis'],
        ),
      ],
    ),
    TasteRescueCategory(
      problem: TasteRescueProblem.tooBitter,
      label: 'Terlalu Pahit',
      subtitle: 'Netralkan dengan garam, gula, atau lemak',
      emoji: '☕',
      solutions: [
        TasteRescueSolution(
          id: 'id_bitter_garam',
          title: 'Tambahkan Sedikit Garam & Gula',
          mechanism:
              'Natrium garam memblokir reseptor rasa pahit di lidah secara alami.',
          actionInstruction:
              'Beri 1/4 sdt garam dan 1/4 sdt gula pasir, aduk dan cicipi.',
          requiredPantrySlugs: ['salt', 'sugar'],
        ),
      ],
    ),
  ];
}
