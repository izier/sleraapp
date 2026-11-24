/**
 * Slera Cold-Start Starter Recipe Seed (25 Original Bilingual EN + ID Recipes)
 *
 * Seeds `recipes/starter_recipe_01` .. `starter_recipe_25` and `users_public/slera_kitchen`
 * idempotently so fresh installations and guest users always see complete, tasty recipes
 * with metric/imperial ingredient IDs, step timers, and bilingual EN/ID translations.
 *
 * Usage:
 *   node scripts/seed_starter_recipes.js --dry-run
 *   node scripts/seed_starter_recipes.js --commit
 */

function loadFirebaseAdmin() {
  try {
    return require("firebase-admin");
  } catch (_) {
    return require("../functions/node_modules/firebase-admin");
  }
}

function buildStarterRecipe({
  id,
  title,
  description,
  titleAlt,
  descriptionAlt,
  servings,
  originalLanguage,
  originRegion,
  tags,
  hardware = [],
  ingredients,
  steps,
}) {
  const altLang = originalLanguage === "id" ? "en" : "id";
  const cleanedIngredients = ingredients.map((ing, index) => ({
    id: `ing_${index + 1}`,
    name: ing.name,
    quantity: ing.quantity,
    unit: ing.unit,
    ingredientId: ing.ingredientId,
    note: ing.note || null,
  }));
  const cleanedSteps = steps.map((step) => ({
    instruction: step.instruction,
    timers: Array.isArray(step.timers) ? step.timers : [],
    imageUrls: [],
    videoUrls: [],
    videoTimestamp: null,
    videoEndTimestamp: null,
  }));

  const searchTokens = new Set();
  for (const text of [title, titleAlt, ...tags, ...cleanedIngredients.map((i) => i.name)]) {
    for (const token of String(text || "").toLowerCase().split(/[^a-z0-9]+/)) {
      if (token.length >= 2) searchTokens.add(token);
    }
  }

  return {
    id,
    title,
    description,
    servings,
    sourceType: "original",
    sourceAuthor: "Slera Kitchen",
    authorId: "slera_kitchen",
    authorName: "Slera Kitchen",
    isVerifiedCreator: true,
    visibility: "public",
    originalLanguage,
    originRegion,
    tags,
    hardware,
    ingredients: cleanedIngredients,
    steps: cleanedSteps,
    translations: {
      [altLang]: {
        title: titleAlt,
        description: descriptionAlt,
      },
    },
    searchKeywords: Array.from(searchTokens).slice(0, 40),
    likesCount: 0,
    commentsCount: 0,
    savesCount: 0,
    plansCount: 0,
    repostsCount: 0,
    ratingAverage: 0,
    ratingCount: 0,
  };
}

const STARTER_RECIPES = [
  buildStarterRecipe({
    id: "starter_recipe_01",
    title: "Nasi Goreng Kampung",
    description: "Nasi goreng rumahan wangi terasi dan kecap manis siap dalam 15 menit.",
    titleAlt: "Village Style Indonesian Fried Rice",
    descriptionAlt: "Savory home-cooked Indonesian fried rice with shallots, garlic, and sweet soy sauce.",
    servings: 2,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Quick", "Rice", "15 Minutes"],
    hardware: ["Wok"],
    ingredients: [
      {name: "Nasi putih dingin", quantity: 400, unit: "gr", ingredientId: "rice"},
      {name: "Telur ayam", quantity: 2, unit: "pcs", ingredientId: "egg"},
      {name: "Bawang merah", quantity: 4, unit: "siung", ingredientId: "shallot"},
      {name: "Bawang putih", quantity: 3, unit: "siung", ingredientId: "garlic"},
      {name: "Kecap manis", quantity: 2, unit: "sdm", ingredientId: "sweet_soy_sauce"},
      {name: "Minyak goreng", quantity: 2, unit: "sdm", ingredientId: "cooking_oil"},
    ],
    steps: [
      {instruction: "Haluskan bawang merah dan bawang putih, lalu tumis hingga harum.", timers: [120]},
      {instruction: "Sisihkan bumbu ke pinggir wajan, masukkan telur dan orak-arik.", timers: [60]},
      {instruction: "Masukkan nasi putih dingin dan kecap manis, aduk dengan api besar hingga berasap ringan.", timers: [240]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_02",
    title: "Soto Ayam Lamongan",
    description: "Kuah kuning segar dengan ayam suwir, soun, dan taburan koya gurih.",
    titleAlt: "Lamongan Turmeric Chicken Soup",
    descriptionAlt: "Fragrant Indonesian yellow chicken soup with glass noodles, lime, and garlic koya crumb.",
    servings: 4,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Soup", "Comfort Food"],
    ingredients: [
      {name: "Dada ayam", quantity: 500, unit: "gr", ingredientId: "chicken_breast"},
      {name: "Serai", quantity: 2, unit: "batang", ingredientId: "lemongrass"},
      {name: "Kunyit bubuk", quantity: 1, unit: "sdt", ingredientId: "turmeric"},
      {name: "Bawang putih", quantity: 4, unit: "siung", ingredientId: "garlic"},
      {name: "Bawang merah", quantity: 6, unit: "siung", ingredientId: "shallot"},
      {name: "Jeruk nipis", quantity: 1, unit: "pcs", ingredientId: "lime"},
    ],
    steps: [
      {instruction: "Tumis bumbu halus bawang putih, bawang merah, dan kunyit bersama serai sampai harum.", timers: [180]},
      {instruction: "Rebus dada ayam dengan tumisan bumbu dan 1.2 liter air selama 20 menit.", timers: [1200]},
      {instruction: "Angkat ayam, suwir-suwir, lalu sajikan dengan kuah panas dan perasan jeruk nipis.", timers: []},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_03",
    title: "Rendang Daging Rumahan",
    description: "Daging sapi empuk dimasak perlahan dalam santan kelapa dan rempah kaya rasa.",
    titleAlt: "Home-Style Beef Rendang",
    descriptionAlt: "Slow-simmered tender beef braised in coconut milk, lemongrass, galangal, and spices.",
    servings: 6,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Slow Cook", "Beef", "Weekend"],
    ingredients: [
      {name: "Daging sapi has dalam", quantity: 750, unit: "gr", ingredientId: "beef"},
      {name: "Santan kental", quantity: 400, unit: "ml", ingredientId: "coconut_milk"},
      {name: "Serai", quantity: 2, unit: "batang", ingredientId: "lemongrass"},
      {name: "Daun jeruk", quantity: 4, unit: "lembar", ingredientId: "kaffir_lime_leaf"},
      {name: "Bawang merah", quantity: 8, unit: "siung", ingredientId: "shallot"},
      {name: "Cabai merah keriting", quantity: 6, unit: "pcs", ingredientId: "chili"},
    ],
    steps: [
      {instruction: "Masak bumbu halus bersama santan, serai, dan daun jeruk sambil diaduk agar santan tidak pecah.", timers: [600]},
      {instruction: "Masukkan potongan daging sapi, kecilkan api, dan masak perlahan sampai kuah mengental gelap.", timers: [3600]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_04",
    title: "Ayam Geprek Sambal Bawang",
    description: "Ayam goreng renyah digeprek dengan sambal bawang putih pedas gurih.",
    titleAlt: "Crispy Smashed Chicken with Garlic Chili Sambal",
    descriptionAlt: "Crunchy fried chicken smashed into fresh garlic and bird's eye chili sambal.",
    servings: 2,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Crispy", "Spicy", "Quick"],
    ingredients: [
      {name: "Paha ayam fillet", quantity: 300, unit: "gr", ingredientId: "chicken_thigh"},
      {name: "Tepung terigu serbaguna", quantity: 100, unit: "gr", ingredientId: "flour"},
      {name: "Cabai rawit merah", quantity: 10, unit: "pcs", ingredientId: "bird_eye_chili"},
      {name: "Bawang putih", quantity: 4, unit: "siung", ingredientId: "garlic"},
      {name: "Minyak goreng", quantity: 250, unit: "ml", ingredientId: "cooking_oil"},
    ],
    steps: [
      {instruction: "Balur ayam dengan tepung berbumbu garam dan merica, lalu goreng keemasan.", timers: [480]},
      {instruction: "Ulek kasar cabai rawit, bawang putih, garam, dan siram dengan 2 sdm minyak panas.", timers: [60]},
      {instruction: "Geprek ayam goreng hangat di atas sambal dan sajikan segera.", timers: []},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_05",
    title: "Sayur Asem Segar",
    description: "Sayur kuah asam jawa segar dengan jagung manis, labu siam, dan melinjo.",
    titleAlt: "Tamarind Vegetable Soup",
    descriptionAlt: "Refreshing sweet-sour Indonesian tamarind broth packed with corn, chayote, and long beans.",
    servings: 4,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Soup", "Vegetarian", "Healthy"],
    ingredients: [
      {name: "Jagung manis potong", quantity: 1, unit: "pcs", ingredientId: "corn"},
      {name: "Labu siam", quantity: 1, unit: "pcs", ingredientId: "chayote"},
      {name: "Kacang panjang", quantity: 100, unit: "gr", ingredientId: "long_bean"},
      {name: "Asam jawa", quantity: 1, unit: "sdm", ingredientId: "tamarind"},
      {name: "Bawang merah", quantity: 5, unit: "siung", ingredientId: "shallot"},
    ],
    steps: [
      {instruction: "Didihkan air bersama irisan bawang merah dan jagung manis sampai jagung empuk.", timers: [420]},
      {instruction: "Masukkan labu siam, kacang panjang, garam, gula, dan air asam jawa hingga matang.", timers: [300]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_06",
    title: "Capcay Kuah Sayur Ayam",
    description: "Tumisan sayur warna-warni berkuah ringan yang sehat dan cepat dimasak.",
    titleAlt: "Mixed Vegetable & Chicken Stir-Fry Soup",
    descriptionAlt: "Lightly thickened stir-fried mixed vegetables and chicken in savory garlic broth.",
    servings: 3,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Healthy", "Quick", "One-Pan"],
    hardware: ["Wok"],
    ingredients: [
      {name: "Wortel iris", quantity: 1, unit: "pcs", ingredientId: "carrot"},
      {name: "Kembang kol", quantity: 150, unit: "gr", ingredientId: "cauliflower"},
      {name: "Sawi putih", quantity: 150, unit: "gr", ingredientId: "napa_cabbage"},
      {name: "Dada ayam iris", quantity: 150, unit: "gr", ingredientId: "chicken_breast"},
      {name: "Bawang putih", quantity: 3, unit: "siung", ingredientId: "garlic"},
      {name: "Saus tiram", quantity: 1, unit: "sdm", ingredientId: "oyster_sauce"},
    ],
    steps: [
      {instruction: "Tumis bawang putih hingga harum, masukkan ayam dan aduk hingga berubah warna.", timers: [180]},
      {instruction: "Tambahkan wortel dan kembang kol bersama 200 ml air dan saus tiram.", timers: [240]},
      {instruction: "Masukkan sawi putih dan larutan maizena, masak sampai kuah mengilap.", timers: [120]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_07",
    title: "Telur Balado Praktis",
    description: "Telur rebus goreng dengan sambal balado tomat merah pedas manis.",
    titleAlt: "Spicy Balado Chili Eggs",
    descriptionAlt: "Pan-blistered boiled eggs glazed in bright red chili and tomato balado sauce.",
    servings: 3,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Budget", "Meal Prep", "Eggs"],
    ingredients: [
      {name: "Telur ayam", quantity: 6, unit: "pcs", ingredientId: "egg"},
      {name: "Cabai merah besar", quantity: 6, unit: "pcs", ingredientId: "red_chili"},
      {name: "Tomat merah", quantity: 2, unit: "pcs", ingredientId: "tomato"},
      {name: "Bawang merah", quantity: 5, unit: "siung", ingredientId: "shallot"},
      {name: "Daun jeruk", quantity: 2, unit: "lembar", ingredientId: "kaffir_lime_leaf"},
    ],
    steps: [
      {instruction: "Rebus telur hingga matang, kupas, lalu goreng sebentar sampai kulit berkulit keemasan.", timers: [600]},
      {instruction: "Tumis bumbu halus cabai, bawang merah, tomat, dan daun jeruk sampai berminyak.", timers: [300]},
      {instruction: "Masukkan telur, bumbui garam dan gula, aduk rata sebelum diangkat.", timers: [120]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_08",
    title: "Mie Goreng Jawa",
    description: "Mie kuning goreng gurih manis dengan kol, sawi, dan kemiri.",
    titleAlt: "Javanese Style Fried Noodles",
    descriptionAlt: "Savory Indonesian stir-fried noodles tossed with candlenut paste, greens, and sweet soy.",
    servings: 2,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Noodles", "Quick"],
    hardware: ["Wok"],
    ingredients: [
      {name: "Mie telur basah", quantity: 250, unit: "gr", ingredientId: "egg_noodles"},
      {name: "Bawang putih", quantity: 3, unit: "siung", ingredientId: "garlic"},
      {name: "Kemiri sangrai", quantity: 2, unit: "pcs", ingredientId: "candlenut"},
      {name: "Sawi hijau", quantity: 100, unit: "gr", ingredientId: "mustard_greens"},
      {name: "Kecap manis", quantity: 2, unit: "sdm", ingredientId: "sweet_soy_sauce"},
      {name: "Telur ayam", quantity: 1, unit: "pcs", ingredientId: "egg"},
    ],
    steps: [
      {instruction: "Haluskan bawang putih dan kemiri, tumis hingga wangi lalu orak-arik telur.", timers: [150]},
      {instruction: "Masukkan mie, sawi hijau, dan kecap manis lalu aduk merata sampai matang.", timers: [240]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_09",
    title: "Gado-Gado Siram",
    description: "Salad sayur rebus khas Nusantara dengan saus kacang creamy dan kerupuk.",
    titleAlt: "Indonesian Peanut Sauce Vegetable Salad",
    descriptionAlt: "Steamed vegetables, tofu, and boiled eggs topped with rich roasted peanut dressing.",
    servings: 2,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Vegetarian", "Healthy", "Salad"],
    ingredients: [
      {name: "Kacang tanah goreng", quantity: 120, unit: "gr", ingredientId: "peanut"},
      {name: "Tahu putih goreng", quantity: 2, unit: "pcs", ingredientId: "tofu"},
      {name: "Kangkung", quantity: 100, unit: "gr", ingredientId: "water_spinach"},
      {name: "Tauge", quantity: 80, unit: "gr", ingredientId: "bean_sprouts"},
      {name: "Telur rebus", quantity: 2, unit: "pcs", ingredientId: "egg"},
      {name: "Gula merah", quantity: 2, unit: "sdm", ingredientId: "palm_sugar"},
    ],
    steps: [
      {instruction: "Rebus kangkung dan tauge sebentar hingga renyah matang, tiriskan.", timers: [180]},
      {instruction: "Haluskan kacang tanah dengan gula merah, bawang putih, dan air hangat sampai lembut.", timers: [180]},
      {instruction: "Tata sayur, tahu, dan telur di piring, siram saus kacang hangat.", timers: []},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_10",
    title: "Opor Ayam Kuning",
    description: "Ayam kuah santan kunyit dan ketumbar lembut cocok untuk makan keluarga.",
    titleAlt: "Fragrant Indonesian Coconut Chicken Curry",
    descriptionAlt: "Mild, aromatic chicken simmered in coconut milk with coriander, turmeric, and lemongrass.",
    servings: 4,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Comfort Food", "Family"],
    ingredients: [
      {name: "Ayam potong", quantity: 600, unit: "gr", ingredientId: "chicken"},
      {name: "Santan", quantity: 350, unit: "ml", ingredientId: "coconut_milk"},
      {name: "Ketumbar bubuk", quantity: 1, unit: "sdt", ingredientId: "coriander"},
      {name: "Serai", quantity: 2, unit: "batang", ingredientId: "lemongrass"},
      {name: "Bawang merah", quantity: 6, unit: "siung", ingredientId: "shallot"},
    ],
    steps: [
      {instruction: "Tumis bumbu halus bawang merah, kunyit, ketumbar, dan serai sampai matang.", timers: [180]},
      {instruction: "Masukkan ayam dan santan, masak api kecil sambil sesekali diaduk sampai empuk.", timers: [1200]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_11",
    title: "Sop Buntut Rumahan",
    description: "Kaldu daging bening kaya pala dan cengkeh dengan wortel serta kentang lembut.",
    titleAlt: "Indonesian Clear Oxtail Soup",
    descriptionAlt: "Clear beef broth infused with nutmeg, cloves, carrots, and potatoes.",
    servings: 4,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Soup", "Beef", "Comfort Food"],
    ingredients: [
      {name: "Buntut sapi", quantity: 700, unit: "gr", ingredientId: "oxtail"},
      {name: "Wortel", quantity: 2, unit: "pcs", ingredientId: "carrot"},
      {name: "Kentang", quantity: 2, unit: "pcs", ingredientId: "potato"},
      {name: "Biji pala parut", quantity: 0.5, unit: "sdt", ingredientId: "nutmeg"},
      {name: "Daun bawang", quantity: 2, unit: "batang", ingredientId: "scallion"},
    ],
    steps: [
      {instruction: "Rebus buntut sapi hingga empuk bersama pala dan cengkeh, buang buih di permukaan.", timers: [3600]},
      {instruction: "Tambahkan potongan wortel dan kentang, masak hingga sayuran lunak.", timers: [600]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_12",
    title: "Martabak Telur Mini Kulit Lumpia",
    description: "Camilan renyah isi telur bebek, daging cincang, dan daun bawang tanpa ribet.",
    titleAlt: "Crispy Mini Savory Stuffed Egg Crepes",
    descriptionAlt: "Quick skillet-fried crispy wrappers filled with spiced minced meat, eggs, and scallions.",
    servings: 4,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Snack", "Crispy", "Quick"],
    ingredients: [
      {name: "Kulit lumpia", quantity: 8, unit: "lembar", ingredientId: "spring_roll_wrapper"},
      {name: "Telur ayam", quantity: 3, unit: "pcs", ingredientId: "egg"},
      {name: "Daun bawang iris", quantity: 4, unit: "batang", ingredientId: "scallion"},
      {name: "Daging sapi cincang", quantity: 100, unit: "gr", ingredientId: "ground_beef"},
      {name: "Bubuk kari", quantity: 0.5, unit: "sdt", ingredientId: "curry_powder"},
    ],
    steps: [
      {instruction: "Tumis daging cincang dengan bubuk kari sampai matang, campur dengan kocokan telur dan daun bawang.", timers: [180]},
      {instruction: "Isi kulit lumpia, lipat persegi, lalu goreng di wajan sampai keemasan renyah.", timers: [240]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_13",
    title: "Bubur Ayam Praktis",
    description: "Bubur gurih lembut dari nasi matang dengan suwiran ayam dan kecap asin.",
    titleAlt: "20-Minute Comfort Chicken Rice Congee",
    descriptionAlt: "Silky stovetop chicken congee simmered quickly from cooked rice with ginger and scallions.",
    servings: 2,
    originalLanguage: "id",
    originRegion: "Indonesia",
    tags: ["Indonesian", "Breakfast", "Comfort Food", "Rice"],
    ingredients: [
      {name: "Nasi putih", quantity: 250, unit: "gr", ingredientId: "rice"},
      {name: "Kaldu ayam", quantity: 800, unit: "ml", ingredientId: "chicken_broth"},
      {name: "Dada ayam suwir", quantity: 120, unit: "gr", ingredientId: "chicken_breast"},
      {name: "Jahe memarkan", quantity: 2, unit: "cm", ingredientId: "ginger"},
      {name: "Kecap asin", quantity: 1, unit: "sdm", ingredientId: "soy_sauce"},
    ],
    steps: [
      {instruction: "Masak nasi dengan kaldu ayam dan jahe sambil diaduk sesekali selama 15 menit hingga mengental.", timers: [900]},
      {instruction: "Sajikan dengan ayam suwir, daun bawang, dan kecap asin.", timers: []},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_14",
    title: "Creamy Garlic Tuscan Chicken",
    description: "Juicy pan-seared chicken breasts simmered in garlic parmesan cream sauce with spinach and sun-dried tomatoes.",
    titleAlt: "Ayam Krim Bawang Putih Tuscan",
    descriptionAlt: "Dada ayam panggang wajan dengan saus krim bawang putih, bayam, dan tomat.",
    servings: 3,
    originalLanguage: "en",
    originRegion: "USA",
    tags: ["High Protein", "Dinner", "One-Pan", "Creamy"],
    ingredients: [
      {name: "Chicken breast", quantity: 500, unit: "g", ingredientId: "chicken_breast"},
      {name: "Garlic cloves", quantity: 4, unit: "cloves", ingredientId: "garlic"},
      {name: "Heavy cream", quantity: 200, unit: "ml", ingredientId: "heavy_cream"},
      {name: "Baby spinach", quantity: 80, unit: "g", ingredientId: "spinach"},
      {name: "Cherry tomatoes", quantity: 150, unit: "g", ingredientId: "tomato"},
      {name: "Parmesan cheese", quantity: 40, unit: "g", ingredientId: "parmesan"},
    ],
    steps: [
      {instruction: "Season and sear chicken breasts in olive oil until golden and cooked through, then set aside.", timers: [480]},
      {instruction: "Saute minced garlic and tomatoes, pour in heavy cream and parmesan, then wilt spinach before returning chicken.", timers: [300]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_15",
    title: "One-Pan Lemon Herb Salmon",
    description: "Flaky baked salmon fillets roasted beside tender asparagus with bright lemon butter.",
    titleAlt: "Salmon Panggang Lemon & Herb",
    descriptionAlt: "Filet salmon panggang lembut dengan mentega lemon, bawang putih, dan asparagus.",
    servings: 2,
    originalLanguage: "en",
    originRegion: "UK",
    tags: ["Seafood", "Healthy", "Quick", "High Protein"],
    hardware: ["Oven"],
    ingredients: [
      {name: "Salmon fillets", quantity: 360, unit: "g", ingredientId: "salmon"},
      {name: "Lemon", quantity: 1, unit: "pcs", ingredientId: "lemon"},
      {name: "Butter", quantity: 30, unit: "g", ingredientId: "butter"},
      {name: "Garlic cloves", quantity: 2, unit: "cloves", ingredientId: "garlic"},
      {name: "Asparagus", quantity: 200, unit: "g", ingredientId: "asparagus"},
    ],
    steps: [
      {instruction: "Arrange salmon and asparagus on a sheet pan, drizzle melted garlic butter and lemon juice over top.", timers: [120]},
      {instruction: "Bake at 200C until salmon flakes easily with a fork.", timers: [720]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_16",
    title: "15-Minute Chili Oil Noodles",
    description: "Springy noodles tossed in sizzling garlic scallion chili oil and savory soy vinegar glaze.",
    titleAlt: "Mie Minyak Cabai 15 Menit",
    descriptionAlt: "Mie kenyal disiram minyak panas bawang putih cabai dengan saus kecap asin gurih.",
    servings: 2,
    originalLanguage: "en",
    originRegion: "USA",
    tags: ["Noodles", "Quick", "Vegan", "15 Minutes"],
    ingredients: [
      {name: "Wheat noodles", quantity: 200, unit: "g", ingredientId: "noodles"},
      {name: "Garlic cloves", quantity: 4, unit: "cloves", ingredientId: "garlic"},
      {name: "Scallions", quantity: 3, unit: "stalks", ingredientId: "scallion"},
      {name: "Chili flakes", quantity: 1.5, unit: "tbsp", ingredientId: "chili_flakes"},
      {name: "Soy sauce", quantity: 2, unit: "tbsp", ingredientId: "soy_sauce"},
      {name: "Neutral cooking oil", quantity: 3, unit: "tbsp", ingredientId: "cooking_oil"},
    ],
    steps: [
      {instruction: "Boil noodles until tender and drain well.", timers: [360]},
      {instruction: "Place garlic, scallions, and chili flakes in a heatproof bowl; pour smoking hot oil over top, stir in soy sauce, and toss with noodles.", timers: [60]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_17",
    title: "Classic Spaghetti Aglio e Olio",
    description: "Minimalist pantry pasta slicked in golden garlic olive oil with chili flakes and parsley.",
    titleAlt: "Spaghetti Aglio e Olio Klasik",
    descriptionAlt: "Pasta praktis minyak zaitun bawang putih dan cabai kering siap dalam 15 menit.",
    servings: 2,
    originalLanguage: "en",
    originRegion: "Europe",
    tags: ["Pasta", "Quick", "Pantry", "Vegetarian"],
    ingredients: [
      {name: "Spaghetti", quantity: 200, unit: "g", ingredientId: "spaghetti"},
      {name: "Garlic cloves", quantity: 5, unit: "cloves", ingredientId: "garlic"},
      {name: "Olive oil", quantity: 60, unit: "ml", ingredientId: "olive_oil"},
      {name: "Chili flakes", quantity: 0.5, unit: "tsp", ingredientId: "chili_flakes"},
      {name: "Fresh parsley", quantity: 15, unit: "g", ingredientId: "parsley"},
    ],
    steps: [
      {instruction: "Boil salted pasta until al dente, reserving 1/2 cup starchy pasta water.", timers: [540]},
      {instruction: "Gently toast sliced garlic in olive oil until pale gold, toss in pasta and splash of pasta water to emulsify.", timers: [180]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_18",
    title: "Fluffy Japanese Tamagoyaki",
    description: "Savory-sweet rolled omelette layered lightly in a skillet for breakfast or bento.",
    titleAlt: "Telur Dadar Gulung Tamagoyaki",
    descriptionAlt: "Omelet gulung lembut khas Jepang dengan kecap asin dan sedikit gula.",
    servings: 2,
    originalLanguage: "en",
    originRegion: "Japan",
    tags: ["Breakfast", "Quick", "Eggs", "Japanese"],
    ingredients: [
      {name: "Eggs", quantity: 4, unit: "pcs", ingredientId: "egg"},
      {name: "Soy sauce", quantity: 1, unit: "tsp", ingredientId: "soy_sauce"},
      {name: "Sugar", quantity: 1, unit: "tsp", ingredientId: "sugar"},
      {name: "Milk or broth", quantity: 2, unit: "tbsp", ingredientId: "milk"},
    ],
    steps: [
      {instruction: "Whisk eggs gently with soy sauce, sugar, and milk.", timers: []},
      {instruction: "Pour thin layers into an oiled nonstick pan, rolling each set layer toward the edge before adding the next.", timers: [240]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_19",
    title: "Crispy Honey Garlic Tofu",
    description: "Golden pan-crisped tofu cubes coated in sticky sweet-savory garlic soy glaze.",
    titleAlt: "Tahu Renyah Saus Madu Bawang Putih",
    descriptionAlt: "Tahu goreng renyah dibalur saus madu, bawang putih, dan kecap asin.",
    servings: 2,
    originalLanguage: "en",
    originRegion: "USA",
    tags: ["Vegetarian", "High Protein", "Quick", "Budget"],
    ingredients: [
      {name: "Firm tofu", quantity: 350, unit: "g", ingredientId: "tofu"},
      {name: "Cornstarch", quantity: 3, unit: "tbsp", ingredientId: "cornstarch"},
      {name: "Honey", quantity: 2, unit: "tbsp", ingredientId: "honey"},
      {name: "Soy sauce", quantity: 2, unit: "tbsp", ingredientId: "soy_sauce"},
      {name: "Garlic cloves", quantity: 3, unit: "cloves", ingredientId: "garlic"},
    ],
    steps: [
      {instruction: "Toss cubed tofu in cornstarch and pan-fry until crisp on all sides.", timers: [420]},
      {instruction: "Simmer honey, soy sauce, and garlic in the pan for 1 minute, then glaze tofu.", timers: [90]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_20",
    title: "Mediterranean Chickpea Bowl",
    description: "Bright no-fuss grain bowl loaded with spiced roasted chickpeas, cucumber, tomato, and lemon tahini.",
    titleAlt: "Mangkuk Kacang Arab Mediterania",
    descriptionAlt: "Mangkuk sehat berisi kacang arab panggang, timun, tomat, dan saus lemon.",
    servings: 2,
    originalLanguage: "en",
    originRegion: "Europe",
    tags: ["Healthy", "Meal Prep", "Vegan", "Mediterranean"],
    ingredients: [
      {name: "Cooked chickpeas", quantity: 240, unit: "g", ingredientId: "chickpeas"},
      {name: "Cucumber", quantity: 1, unit: "pcs", ingredientId: "cucumber"},
      {name: "Tomatoes", quantity: 2, unit: "pcs", ingredientId: "tomato"},
      {name: "Olive oil", quantity: 2, unit: "tbsp", ingredientId: "olive_oil"},
      {name: "Lemon juice", quantity: 2, unit: "tbsp", ingredientId: "lemon"},
    ],
    steps: [
      {instruction: "Crisp drained chickpeas in olive oil with cumin and paprika.", timers: [360]},
      {instruction: "Serve warm chickpeas over chopped cucumber and tomatoes dressed with lemon olive oil.", timers: []},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_21",
    title: "Sheet-Pan Chicken Fajitas",
    description: "Roasted spiced chicken strips and sweet bell peppers ready for warm tortillas with zero stovetop splatter.",
    titleAlt: "Fajitas Ayam & Paprika Panggang",
    descriptionAlt: "Irisan ayam berbumbu panggang bersama paprika dan bawang bombay di satu loyang.",
    servings: 4,
    originalLanguage: "en",
    originRegion: "Mexico",
    tags: ["Meal Prep", "One-Pan", "High Protein"],
    hardware: ["Oven"],
    ingredients: [
      {name: "Chicken breast strips", quantity: 500, unit: "g", ingredientId: "chicken_breast"},
      {name: "Bell peppers", quantity: 2, unit: "pcs", ingredientId: "bell_pepper"},
      {name: "Onion", quantity: 1, unit: "pcs", ingredientId: "onion"},
      {name: "Lime", quantity: 1, unit: "pcs", ingredientId: "lime"},
      {name: "Olive oil", quantity: 2, unit: "tbsp", ingredientId: "olive_oil"},
    ],
    steps: [
      {instruction: "Toss sliced chicken, bell peppers, and onion with olive oil, paprika, and cumin on a sheet pan.", timers: [120]},
      {instruction: "Roast at 220C until charred on the edges, finish with fresh lime juice.", timers: [1080]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_22",
    title: "Creamy Tomato Basil Soup",
    description: "Velvety roasted tomato soup finished with sweet cream and fragrant fresh basil.",
    titleAlt: "Sup Krim Tomat & Basil",
    descriptionAlt: "Sup tomat lembut gurih dengan daun basil segar dan sedikit krim.",
    servings: 3,
    originalLanguage: "en",
    originRegion: "UK",
    tags: ["Soup", "Vegetarian", "Comfort Food"],
    hardware: ["Blender"],
    ingredients: [
      {name: "Ripe tomatoes", quantity: 600, unit: "g", ingredientId: "tomato"},
      {name: "Onion", quantity: 1, unit: "pcs", ingredientId: "onion"},
      {name: "Garlic cloves", quantity: 3, unit: "cloves", ingredientId: "garlic"},
      {name: "Heavy cream", quantity: 80, unit: "ml", ingredientId: "heavy_cream"},
      {name: "Fresh basil", quantity: 15, unit: "g", ingredientId: "basil"},
    ],
    steps: [
      {instruction: "Saute onion and garlic until soft, add chopped tomatoes and simmer 15 minutes.", timers: [900]},
      {instruction: "Blend smooth with fresh basil and swirl in heavy cream before serving.", timers: [120]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_23",
    title: "Thai Basil Chicken (Pad Kra Pao)",
    description: "Fiery aromatic minced chicken stir-fried with holy basil and topped with a crispy fried egg.",
    titleAlt: "Ayam Tumis Kemangi Thailand (Pad Kra Pao)",
    descriptionAlt: "Daging ayam cincang tumis bawang putih, cabai, dan daun kemangi segar.",
    servings: 2,
    originalLanguage: "en",
    originRegion: "Other",
    tags: ["Quick", "Spicy", "15 Minutes", "High Protein"],
    hardware: ["Wok"],
    ingredients: [
      {name: "Ground chicken", quantity: 350, unit: "g", ingredientId: "ground_chicken"},
      {name: "Garlic cloves", quantity: 4, unit: "cloves", ingredientId: "garlic"},
      {name: "Bird's eye chilies", quantity: 3, unit: "pcs", ingredientId: "bird_eye_chili"},
      {name: "Soy sauce", quantity: 1.5, unit: "tbsp", ingredientId: "soy_sauce"},
      {name: "Basil leaves", quantity: 30, unit: "g", ingredientId: "basil"},
      {name: "Eggs", quantity: 2, unit: "pcs", ingredientId: "egg"},
    ],
    steps: [
      {instruction: "Fry two sunny-side eggs until crispy at the edges and set aside.", timers: [180]},
      {instruction: "Stir-fry minced garlic and chilies, add ground chicken and soy sauce, then fold in basil leaves right off the heat.", timers: [300]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_24",
    title: "Banana Oat Pancakes",
    description: "Naturally sweet blender pancakes packed with ripe banana, rolled oats, and eggs.",
    titleAlt: "Pancake Pisang & Oat",
    descriptionAlt: "Pancake lembut sehat berbahan pisang matang, oat, dan telur.",
    servings: 2,
    originalLanguage: "en",
    originRegion: "Australia",
    tags: ["Breakfast", "Healthy", "Quick", "Vegetarian"],
    hardware: ["Blender"],
    ingredients: [
      {name: "Ripe bananas", quantity: 2, unit: "pcs", ingredientId: "banana"},
      {name: "Rolled oats", quantity: 100, unit: "g", ingredientId: "oats"},
      {name: "Eggs", quantity: 2, unit: "pcs", ingredientId: "egg"},
      {name: "Milk", quantity: 60, unit: "ml", ingredientId: "milk"},
    ],
    steps: [
      {instruction: "Blend bananas, oats, eggs, and milk until smooth.", timers: [60]},
      {instruction: "Griddle small pancakes over medium-low heat 2 minutes per side until golden.", timers: [240]},
    ],
  }),
  buildStarterRecipe({
    id: "starter_recipe_25",
    title: "Overnight Berry Chia Parfait",
    description: "Make-ahead creamy chia pudding layered with yogurt and fresh berries for grab-and-go mornings.",
    titleAlt: "Parfait Chia & Beri Semalaman",
    descriptionAlt: "Puding biji chia lembut berlapis yogurt dan beri segar untuk sarapan praktis.",
    servings: 2,
    originalLanguage: "en",
    originRegion: "Australia",
    tags: ["Breakfast", "Meal Prep", "No-Cook", "Healthy"],
    ingredients: [
      {name: "Chia seeds", quantity: 40, unit: "g", ingredientId: "chia_seeds"},
      {name: "Milk", quantity: 240, unit: "ml", ingredientId: "milk"},
      {name: "Yogurt", quantity: 120, unit: "g", ingredientId: "yogurt"},
      {name: "Mixed berries", quantity: 120, unit: "g", ingredientId: "berries"},
      {name: "Honey", quantity: 1, unit: "tbsp", ingredientId: "honey"},
    ],
    steps: [
      {instruction: "Whisk chia seeds, milk, and honey in jars; chill at least 4 hours or overnight.", timers: []},
      {instruction: "Top chilled chia pudding with yogurt and berries right before eating.", timers: []},
    ],
  }),
];

function validateStarterRecipes(recipes = STARTER_RECIPES) {
  if (!Array.isArray(recipes) || recipes.length < 25) {
    throw new Error(`Expected at least 25 starter recipes, got ${recipes.length}`);
  }
  const ids = new Set();
  for (const r of recipes) {
    if (!r.id || ids.has(r.id)) {
      throw new Error(`Duplicate or missing recipe id: ${r.id}`);
    }
    ids.add(r.id);
    if (!r.title || !r.description) {
      throw new Error(`Missing title/description on ${r.id}`);
    }
    if (!Array.isArray(r.ingredients) || r.ingredients.length < 3) {
      throw new Error(`Too few ingredients on ${r.id}`);
    }
    if (!Array.isArray(r.steps) || r.steps.length < 2) {
      throw new Error(`Too few steps on ${r.id}`);
    }
    if (r.visibility !== "public" || !r.translations) {
      throw new Error(`Starter recipe must be public with translations: ${r.id}`);
    }
  }
  return true;
}

async function commitStarterRecipes() {
  const admin = loadFirebaseAdmin();
  if (!admin.apps.length) {
    admin.initializeApp();
  }
  const db = admin.firestore();
  const batch = db.batch();

  batch.set(
      db.collection("users_public").doc("slera_kitchen"),
      {
        username: "slerakitchen",
        displayName: "Slera Kitchen",
        bio: "Official curated pantry-friendly recipes in English & Bahasa Indonesia.",
        subscriptionTier: "pro",
        allowChatFrom: "anyone",
        updatedAt: admin.firestore.FieldValue.serverTimestamp(),
      },
      {merge: true},
  );

  for (const recipe of STARTER_RECIPES) {
    const {id, ...payload} = recipe;
    batch.set(
        db.collection("recipes").doc(id),
        {
          ...payload,
          createdAt: admin.firestore.FieldValue.serverTimestamp(),
        },
        {merge: true},
    );
  }

  await batch.commit();
  console.log(`Committed ${STARTER_RECIPES.length} starter recipes + slera_kitchen profile.`);
}

async function main() {
  validateStarterRecipes();
  const isCommit = process.argv.includes("--commit");
  const enCount = STARTER_RECIPES.filter((r) => r.originalLanguage === "en").length;
  const idCount = STARTER_RECIPES.filter((r) => r.originalLanguage === "id").length;

  console.log(
      `[seed_starter_recipes] Validated ${STARTER_RECIPES.length} starter recipes (${idCount} ID, ${enCount} EN).`,
  );

  if (isCommit) {
    await commitStarterRecipes();
  } else {
    console.log("[seed_starter_recipes] Dry-run complete. Re-run with --commit to write to Firestore.");
  }
}

if (require.main === module) {
  main().catch((err) => {
    console.error("[seed_starter_recipes] Error:", err);
    process.exit(1);
  });
}

module.exports = {
  STARTER_RECIPES,
  validateStarterRecipes,
};
