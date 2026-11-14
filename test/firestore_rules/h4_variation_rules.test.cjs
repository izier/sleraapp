const fs = require('node:fs');
const path = require('node:path');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {
  collection,
  doc,
  getDocs,
  getDoc,
  limit,
  orderBy,
  query,
  setDoc,
  Timestamp,
  where,
} = require('firebase/firestore');

describe('H4 Firestore public variation rules', function () {
  this.timeout(30000);

  let testEnv;

  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId: 'slera-h4-rules-test',
      firestore: {
        rules: fs.readFileSync(
          path.join(__dirname, '..', '..', 'firestore.rules'),
          'utf8',
        ),
      },
    });
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
  });

  after(async () => {
    await testEnv.cleanup();
  });

  function authed(uid) {
    return testEnv.authenticatedContext(uid).firestore();
  }

  function anon() {
    return testEnv.unauthenticatedContext().firestore();
  }

  async function seed(pathValue, data) {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), pathValue), data);
    });
  }

  it('allows public backend-created variation recipes to be read anonymously', async () => {
    await seed(
      'recipes/parent_1_var_halal',
      variationRecipe({
        id: 'parent_1_var_halal',
        parentRecipeId: 'parent_1',
        goalKey: 'halal',
      }),
    );

    await assertSucceeds(
      getDoc(doc(anon(), 'recipes/parent_1_var_halal')),
    );
  });

  it('blocks clients from creating public variation recipe documents', async () => {
    await assertFails(
      setDoc(
        doc(authed('alice'), 'recipes/parent_1_var_halal'),
        variationRecipe({
          id: 'parent_1_var_halal',
          parentRecipeId: 'parent_1',
          goalKey: 'halal',
          authorId: 'alice',
        }),
      ),
    );
  });

  it('allows public backend-created inspired recipes to be read anonymously', async () => {
    await seed(
      'recipes/inspired_1',
      variationRecipe({
        id: 'inspired_1',
        title: 'Lentil Curry Inspired by Fried Chicken',
        sourceType: 'manual',
        parentRecipeId: null,
        variationKind: null,
        goalKey: null,
        relationshipGrade: 'new_recipe_candidate',
        relationshipReason: 'Changes the core dish identity.',
        inspiredByRecipeId: 'parent_1',
        inspiredByVariationRequest: 'Turn it into a vegan lentil curry',
        titleLower: 'lentil curry inspired by fried chicken',
        searchTokens: ['lentil', 'curry', 'fried', 'chicken'],
      }),
    );

    await assertSucceeds(getDoc(doc(anon(), 'recipes/inspired_1')));
  });

  it('allows public recipe list queries without exposing private recipes', async () => {
    await seed(
      'recipes/public_recipe',
      variationRecipe({
        id: 'public_recipe',
        sourceType: 'manual',
        authorId: 'alice',
        parentRecipeId: null,
      }),
    );
    await seed(
      'recipes/private_recipe',
      variationRecipe({
        id: 'private_recipe',
        sourceType: 'manual',
        authorId: 'alice',
        parentRecipeId: null,
        visibility: 'private',
      }),
    );

    const publicRecipes = query(
      collection(anon(), 'recipes'),
      where('visibility', '==', 'public'),
    );
    const snapshot = await assertSucceeds(getDocs(publicRecipes));
    const ids = snapshot.docs.map((doc) => doc.id);
    if (!ids.includes('public_recipe') || ids.includes('private_recipe')) {
      throw new Error(`Unexpected public recipe list result: ${ids.join(',')}`);
    }
  });

  it('allows the ordered public Home feed query anonymously', async () => {
    await seed(
      'recipes/public_old',
      variationRecipe({
        id: 'public_old',
        sourceType: 'manual',
        authorId: 'alice',
        parentRecipeId: null,
        createdAt: Timestamp.fromDate(new Date('2026-06-01T00:00:00Z')),
      }),
    );
    await seed(
      'recipes/public_new',
      variationRecipe({
        id: 'public_new',
        sourceType: 'manual',
        authorId: 'bob',
        parentRecipeId: null,
        createdAt: Timestamp.fromDate(new Date('2026-06-05T00:00:00Z')),
      }),
    );
    await seed(
      'recipes/private_new',
      variationRecipe({
        id: 'private_new',
        sourceType: 'manual',
        authorId: 'alice',
        parentRecipeId: null,
        visibility: 'private',
        createdAt: Timestamp.fromDate(new Date('2026-06-06T00:00:00Z')),
      }),
    );

    const feedQuery = query(
      collection(anon(), 'recipes'),
      where('visibility', '==', 'public'),
      orderBy('createdAt', 'desc'),
      limit(10),
    );
    const snapshot = await assertSucceeds(getDocs(feedQuery));
    const ids = snapshot.docs.map((doc) => doc.id);
    if (ids.join(',') !== 'public_new,public_old') {
      throw new Error(`Unexpected ordered feed result: ${ids.join(',')}`);
    }
  });

  it('allows public Search token and tag queries without exposing private recipes', async () => {
    await seed(
      'recipes/public_nasi',
      variationRecipe({
        id: 'public_nasi',
        sourceType: 'manual',
        authorId: 'alice',
        parentRecipeId: null,
        searchTokens: ['nasi', 'goreng'],
        tagSlugs: ['indonesian', 'quick'],
        createdAt: Timestamp.fromDate(new Date('2026-06-05T00:00:00Z')),
      }),
    );
    await seed(
      'recipes/private_nasi',
      variationRecipe({
        id: 'private_nasi',
        sourceType: 'manual',
        authorId: 'bob',
        parentRecipeId: null,
        visibility: 'private',
        searchTokens: ['nasi', 'goreng'],
        tagSlugs: ['indonesian', 'quick'],
        createdAt: Timestamp.fromDate(new Date('2026-06-06T00:00:00Z')),
      }),
    );

    const tokenQuery = query(
      collection(anon(), 'recipes'),
      where('visibility', '==', 'public'),
      where('searchTokens', 'array-contains-any', ['nasi']),
      orderBy('createdAt', 'desc'),
    );
    const tokenSnapshot = await assertSucceeds(getDocs(tokenQuery));
    const tokenIds = tokenSnapshot.docs.map((doc) => doc.id);
    if (tokenIds.join(',') !== 'public_nasi') {
      throw new Error(`Unexpected token search result: ${tokenIds.join(',')}`);
    }

    const tagQuery = query(
      collection(anon(), 'recipes'),
      where('visibility', '==', 'public'),
      where('tagSlugs', 'array-contains-any', ['indonesian']),
      orderBy('createdAt', 'desc'),
    );
    const tagSnapshot = await assertSucceeds(getDocs(tagQuery));
    const tagIds = tagSnapshot.docs.map((doc) => doc.id);
    if (tagIds.join(',') !== 'public_nasi') {
      throw new Error(`Unexpected tag search result: ${tagIds.join(',')}`);
    }
  });

  it('allows public variation lookup queries without exposing private variations', async () => {
    await seed(
      'recipes/parent_1_var_halal',
      variationRecipe({
        id: 'parent_1_var_halal',
        parentRecipeId: 'parent_1',
        goalKey: 'halal',
      }),
    );
    await seed(
      'recipes/parent_1_var_private',
      variationRecipe({
        id: 'parent_1_var_private',
        parentRecipeId: 'parent_1',
        goalKey: 'private_goal',
        visibility: 'private',
      }),
    );

    const variationsQuery = query(
      collection(anon(), 'recipes'),
      where('parentRecipeId', '==', 'parent_1'),
      where('sourceType', '==', 'variation'),
      where('visibility', '==', 'public'),
    );
    const snapshot = await assertSucceeds(getDocs(variationsQuery));
    const ids = snapshot.docs.map((doc) => doc.id);
    if (ids.join(',') !== 'parent_1_var_halal') {
      throw new Error(`Unexpected public variation list result: ${ids.join(',')}`);
    }
  });

  it('keeps direct private recipe reads owner-only while public reads stay anonymous', async () => {
    await seed(
      'recipes/public_recipe',
      variationRecipe({
        id: 'public_recipe',
        sourceType: 'manual',
        authorId: 'alice',
        parentRecipeId: null,
      }),
    );
    await seed(
      'recipes/private_recipe',
      variationRecipe({
        id: 'private_recipe',
        sourceType: 'manual',
        authorId: 'alice',
        parentRecipeId: null,
        visibility: 'private',
      }),
    );

    await assertSucceeds(getDoc(doc(anon(), 'recipes/public_recipe')));
    await assertFails(getDoc(doc(anon(), 'recipes/private_recipe')));
    await assertSucceeds(getDoc(doc(authed('alice'), 'recipes/private_recipe')));
    await assertFails(getDoc(doc(authed('bob'), 'recipes/private_recipe')));
  });

  it('allows legacy manual recipes without visibility while keeping legacy imported ones owner-only', async () => {
    const legacyManual = variationRecipe({
      id: 'legacy_manual',
      sourceType: 'manual',
      authorId: 'alice',
      parentRecipeId: null,
    });
    delete legacyManual.visibility;

    const legacyImported = variationRecipe({
      id: 'legacy_imported',
      sourceType: 'imported',
      authorId: 'alice',
      parentRecipeId: null,
    });
    delete legacyImported.visibility;

    await seed('recipes/legacy_manual', legacyManual);
    await seed('recipes/legacy_imported', legacyImported);

    await assertSucceeds(getDoc(doc(authed('bob'), 'recipes/legacy_manual')));
    await assertFails(getDoc(doc(authed('bob'), 'recipes/legacy_imported')));
    await assertSucceeds(getDoc(doc(authed('alice'), 'recipes/legacy_imported')));
  });

  it('allows legacy manual recipes with explicit null visibility/sourceType while blocking null-visibility imported ones', async () => {
    await seed(
      'recipes/null_manual',
      variationRecipe({
        id: 'null_manual',
        sourceType: null,
        authorId: 'alice',
        parentRecipeId: null,
        visibility: null,
      }),
    );
    await seed(
      'recipes/null_imported',
      variationRecipe({
        id: 'null_imported',
        sourceType: 'imported',
        authorId: 'alice',
        parentRecipeId: null,
        visibility: null,
      }),
    );

    await assertSucceeds(getDoc(doc(authed('bob'), 'recipes/null_manual')));
    await assertFails(getDoc(doc(authed('bob'), 'recipes/null_imported')));
    await assertSucceeds(getDoc(doc(authed('alice'), 'recipes/null_imported')));
  });

  it('allows signed-in users to list their own private recipes but blocks broad private-prone lists', async () => {
    await seed(
      'recipes/alice_public',
      variationRecipe({
        id: 'alice_public',
        sourceType: 'manual',
        authorId: 'alice',
        parentRecipeId: null,
      }),
    );
    await seed(
      'recipes/alice_private',
      variationRecipe({
        id: 'alice_private',
        sourceType: 'manual',
        authorId: 'alice',
        parentRecipeId: null,
        visibility: 'private',
      }),
    );
    await seed(
      'recipes/bob_private',
      variationRecipe({
        id: 'bob_private',
        sourceType: 'manual',
        authorId: 'bob',
        parentRecipeId: null,
        visibility: 'private',
      }),
    );

    const ownRecipes = query(
      collection(authed('alice'), 'recipes'),
      where('authorId', '==', 'alice'),
    );
    const snapshot = await assertSucceeds(getDocs(ownRecipes));
    const ids = snapshot.docs.map((doc) => doc.id).sort();
    if (ids.join(',') !== 'alice_private,alice_public') {
      throw new Error(`Unexpected own recipe list result: ${ids.join(',')}`);
    }

    await assertFails(getDocs(collection(anon(), 'recipes')));
    await assertFails(
      getDocs(
        query(
          collection(anon(), 'recipes'),
          where('authorId', '==', 'alice'),
        ),
      ),
    );
  });

  it('blocks invalid recipe relationship grades', async () => {
    await assertFails(
      setDoc(
        doc(authed('alice'), 'recipes/alice_recipe'),
        variationRecipe({
          id: 'alice_recipe',
          authorId: 'alice',
          sourceType: 'manual',
          parentRecipeId: null,
          variationKind: null,
          goalKey: null,
          relationshipGrade: 'not_a_grade',
          inspiredByRecipeId: null,
          inspiredByVariationRequest: null,
        }),
      ),
    );
  });

  it('keeps variation audit metadata server-only', async () => {
    await seed('recipe_variation_audits/variation_1', {
      recipeId: 'variation_1',
      parentRecipeId: 'parent_1',
      requesterUserId: 'alice',
      variationKind: 'template',
      goalKey: 'halal',
      goal: 'Halal',
      createdAt: Timestamp.fromDate(new Date('2026-06-03T00:00:00Z')),
    });

    await assertFails(
      getDoc(doc(authed('alice'), 'recipe_variation_audits/variation_1')),
    );
    await assertFails(
      setDoc(doc(authed('alice'), 'recipe_variation_audits/variation_2'), {
        recipeId: 'variation_2',
      }),
    );
  });
});

function variationRecipe(overrides = {}) {
  return {
    id: 'variation_1',
    title: 'Halal Test Recipe',
    description: '',
    ingredients: [],
    steps: [],
    authorId: 'slera_ai',
    createdAt: Timestamp.fromDate(new Date('2026-06-03T00:00:00Z')),
    servings: 1,
    sourceType: 'variation',
    sourceUrl: 'https://example.com/parent',
    sourceAuthor: 'SLERA',
    originalLanguage: 'en',
    tags: [],
    imageUrls: [],
    videoUrl: null,
    mainImageUrl: null,
    thumbnailUrl: null,
    notes: null,
    portionSize: null,
    hardware: [],
    originRegion: null,
    translations: {},
    variations: {},
    visibility: 'public',
    parentRecipeId: 'parent_1',
    variationKind: 'template',
    goalKey: 'halal',
    generatedGoalSummary: 'Halal',
    relationshipGrade: 'template_variation',
    relationshipReason: 'Preserves the dish while removing conflicts.',
    inspiredByRecipeId: null,
    inspiredByVariationRequest: null,
    titleLower: 'halal test recipe',
    searchTokens: ['halal', 'test', 'recipe'],
    tagSlugs: [],
    hardwareSlugs: [],
    language: 'en',
    ...overrides,
  };
}
