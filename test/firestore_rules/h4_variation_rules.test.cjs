const fs = require('node:fs');
const path = require('node:path');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  Timestamp,
} = require('firebase/firestore');

describe('H4 Firestore public variation rules', function () {
  this.timeout(30000);

  let testEnv;

  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId: 'bumbu-h4-rules-test',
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
    authorId: 'bumbu_ai',
    createdAt: Timestamp.fromDate(new Date('2026-06-03T00:00:00Z')),
    servings: 1,
    sourceType: 'variation',
    sourceUrl: 'https://example.com/parent',
    sourceAuthor: 'BUMBU',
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
