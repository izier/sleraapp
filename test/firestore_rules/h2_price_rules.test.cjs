const fs = require('node:fs');
const path = require('node:path');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {
  collection,
  deleteDoc,
  doc,
  getDoc,
  getDocs,
  query,
  setDoc,
  updateDoc,
  where,
  serverTimestamp,
  Timestamp,
} = require('firebase/firestore');
const assert = require('node:assert/strict');

const projectId = 'slera-h2-rules-test';

describe('H2 Firestore price and history rules', function () {
  this.timeout(30000);

  let testEnv;

  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId,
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
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(doc(db, 'households', 'house_1'), {
        ownerId: 'alice',
        memberIds: ['alice', 'bob'],
      });
    });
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

  it('allows a user to manage only their generated national price estimates', async () => {
    const aliceDb = authed('alice');
    const estimateRef = doc(
      aliceDb,
      'users/alice/generated_price_estimates/soy_sauce_indonesia_idr_250_ml',
    );

    await assertSucceeds(setDoc(estimateRef, generatedEstimate()));
    await assertSucceeds(getDoc(estimateRef));
    await assertSucceeds(
      updateDoc(estimateRef, {
        estimatedPrice: 8500,
        minPrice: 7500,
        maxPrice: 9500,
      }),
    );
    await assertSucceeds(deleteDoc(estimateRef));

    const bobDb = authed('bob');
    await assertFails(
      getDoc(
        doc(
          bobDb,
          'users/alice/generated_price_estimates/soy_sauce_indonesia_idr_250_ml',
        ),
      ),
    );
    await assertFails(
      setDoc(
        doc(
          bobDb,
          'users/alice/generated_price_estimates/soy_sauce_indonesia_idr_250_ml',
        ),
        generatedEstimate({ userId: 'alice' }),
      ),
    );
  });

  it('rejects generated estimate schema abuse', async () => {
    const aliceDb = authed('alice');
    const estimateRef = doc(
      aliceDb,
      'users/alice/generated_price_estimates/bad_estimate',
    );

    await assertFails(
      setDoc(
        estimateRef,
        generatedEstimate({
          id: 'bad_estimate',
          source: 'local_index',
        }),
      ),
    );
    await assertFails(
      setDoc(
        estimateRef,
        generatedEstimate({
          id: 'bad_estimate',
          minPrice: 10000,
          estimatedPrice: 8000,
          maxPrice: 9000,
        }),
      ),
    );
    await assertFails(
      setDoc(estimateRef, {
        ...generatedEstimate({ id: 'bad_estimate' }),
        extraData: true,
      }),
    );
  });

  it('allows a user to manage only their recipe cost sidecars', async () => {
    const aliceDb = authed('alice');
    const sidecarRef = doc(aliceDb, `users/alice/recipe_cost_sidecars/${sidecarId()}`);

    await assertSucceeds(setDoc(sidecarRef, recipeCostSidecar()));
    await assertSucceeds(getDoc(sidecarRef));
    await assertSucceeds(
      updateDoc(sidecarRef, {
        totalCost: 18000,
        totalMin: 16000,
        totalMax: 20000,
        pricePerServing: 4500,
      }),
    );

    const bobDb = authed('bob');
    await assertFails(getDoc(doc(bobDb, `users/alice/recipe_cost_sidecars/${sidecarId()}`)));
    await assertFails(
      setDoc(
        doc(bobDb, `users/alice/recipe_cost_sidecars/${sidecarId()}`),
        recipeCostSidecar({ userId: 'alice' }),
      ),
    );
  });

  it('allows read-only public parser generated recipe sidecars', async () => {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      const db = context.firestore();
      await setDoc(
        doc(db, `recipe_generated_price_sidecars/${sidecarId()}`),
        recipeCostSidecar({userId: 'parser_import'}),
      );
    });

    await assertSucceeds(
      getDoc(doc(anon(), `recipe_generated_price_sidecars/${sidecarId()}`)),
    );
    await assertSucceeds(
      getDoc(
        doc(authed('alice'), `recipe_generated_price_sidecars/${sidecarId()}`),
      ),
    );
    await assertFails(
      setDoc(
        doc(authed('alice'), 'recipe_generated_price_sidecars/client_sidecar'),
        recipeCostSidecar({
          id: 'client_sidecar',
          userId: 'parser_import',
        }),
      ),
    );
  });

  it('rejects malformed recipe cost sidecars', async () => {
    const aliceDb = authed('alice');
    await assertFails(
      setDoc(
        doc(aliceDb, 'users/alice/recipe_cost_sidecars/bad_sidecar'),
        recipeCostSidecar({
          id: 'bad_sidecar',
          ingredientRevision: 'not-a-sha',
        }),
      ),
    );
    await assertFails(
      setDoc(
        doc(aliceDb, 'users/alice/recipe_cost_sidecars/bad_totals'),
        recipeCostSidecar({
          id: 'bad_totals',
          totalMin: 20000,
          totalCost: 18000,
          totalMax: 19000,
        }),
      ),
    );
  });

  it('allows self-owned shopping history snapshots and blocks updates', async () => {
    const aliceDb = authed('alice');
    const historyRef = doc(aliceDb, 'shopping_history/shop_1');

    await assertSucceeds(setDoc(historyRef, shoppingHistory()));
    await assertSucceeds(getDoc(historyRef));
    await assertFails(updateDoc(historyRef, { costTotal: 25000 }));

    const bobDb = authed('bob');
    await assertSucceeds(getDoc(doc(bobDb, 'shopping_history/shop_1')));
    await assertSucceeds(
      getDocs(
        query(
          collection(bobDb, 'shopping_history'),
          where('householdId', '==', 'house_1'),
        ),
      ),
    );
    await assertSucceeds(
      getDocs(
        query(
          collection(aliceDb, 'shopping_history'),
          where('userId', '==', 'alice'),
        ),
      ),
    );
    const charlieDb = authed('charlie');
    await assertFails(getDoc(doc(charlieDb, 'shopping_history/shop_1')));
    await assertFails(
      getDocs(
        query(
          collection(charlieDb, 'shopping_history'),
          where('householdId', '==', 'house_1'),
        ),
      ),
    );
    await assertFails(getDoc(doc(anon(), 'shopping_history/shop_1')));
  });

  it('rejects invalid shopping history cost snapshots', async () => {
    const aliceDb = authed('alice');
    await assertFails(
      setDoc(
        doc(aliceDb, 'shopping_history/bad_price_count'),
        shoppingHistory({ costItemCount: 1, costPricedItemCount: 2 }),
      ),
    );
    await assertFails(
      setDoc(
        doc(aliceDb, 'shopping_history/bad_total'),
        shoppingHistory({ costTotal: -1 }),
      ),
    );
    await assertFails(
      setDoc(doc(aliceDb, 'shopping_history/extra'), {
        ...shoppingHistory(),
        extraData: true,
      }),
    );
  });

  it('allows self-owned cooking history snapshots and only approved updates', async () => {
    const aliceDb = authed('alice');
    const historyRef = doc(aliceDb, 'cooking_history/cook_1');

    await assertSucceeds(setDoc(historyRef, cookingHistory()));
    await assertSucceeds(getDoc(historyRef));
    await assertSucceeds(
      updateDoc(historyRef, {
        pantryDeductionUndone: true,
        pantryDeductionUndoneAt: serverTimestamp(),
      }),
    );
    await assertSucceeds(
      setDoc(
        historyRef,
        {
          leftoversRecorded: true,
          leftoverLineId: 'leftover_line_1',
          leftoverServings: 2,
          leftoversRecordedAt: serverTimestamp(),
        },
        { merge: true },
      ),
    );
    await assertFails(updateDoc(historyRef, { costTotal: 24000 }));

    const bobDb = authed('bob');
    await assertSucceeds(getDoc(doc(bobDb, 'cooking_history/cook_1')));
    await assertSucceeds(
      getDocs(
        query(
          collection(bobDb, 'cooking_history'),
          where('householdId', '==', 'house_1'),
        ),
      ),
    );
    await assertSucceeds(
      getDocs(
        query(
          collection(aliceDb, 'cooking_history'),
          where('userId', '==', 'alice'),
        ),
      ),
    );
    const charlieDb = authed('charlie');
    await assertFails(getDoc(doc(charlieDb, 'cooking_history/cook_1')));
    await assertFails(
      getDocs(
        query(
          collection(charlieDb, 'cooking_history'),
          where('householdId', '==', 'house_1'),
        ),
      ),
    );
  });

  it('rejects invalid cooking history cost snapshots', async () => {
    const aliceDb = authed('alice');
    await assertFails(
      setDoc(
        doc(aliceDb, 'cooking_history/bad_cost'),
        cookingHistory({ costTotal: -1 }),
      ),
    );
    await assertFails(
      setDoc(
        doc(aliceDb, 'cooking_history/bad_flag'),
        cookingHistory({ costGeneratedNational: 'yes' }),
      ),
    );
    await assertFails(
      setDoc(doc(aliceDb, 'cooking_history/extra'), {
        ...cookingHistory(),
        extraData: true,
      }),
    );
  });
});

function generatedEstimate(overrides = {}) {
  const generatedAt = Timestamp.fromDate(new Date('2026-06-03T00:00:00Z'));
  const expiresAt = Timestamp.fromDate(new Date('2026-06-17T00:00:00Z'));
  return {
    id: 'soy_sauce_indonesia_idr_250_ml',
    userId: 'alice',
    ingredientId: 'soy_sauce',
    ingredient: 'Soy sauce',
    region: 'Indonesia',
    currency: 'IDR',
    quantity: 250,
    unit: 'ml',
    estimatedPrice: 8000,
    minPrice: 7000,
    maxPrice: 9000,
    confidence: 0.6,
    source: 'generated_national',
    generatedAt,
    expiresAt,
    model: 'firebase_ai',
    templateVersion: 'recipe-price-estimator',
    ...overrides,
  };
}

function sidecarId() {
  return `recipe_1_indonesia_idr_4_${'a'.repeat(64)}`;
}

function recipeCostSidecar(overrides = {}) {
  const generatedAt = Timestamp.fromDate(new Date('2026-06-03T00:00:00Z'));
  const expiresAt = Timestamp.fromDate(new Date('2026-06-17T00:00:00Z'));
  return {
    id: sidecarId(),
    userId: 'alice',
    recipeId: 'recipe_1',
    region: 'Indonesia',
    currency: 'IDR',
    servings: 4,
    ingredientRevision: 'a'.repeat(64),
    totalCost: 16000,
    totalMin: 14000,
    totalMax: 18000,
    pricePerServing: 4000,
    priceCount: 2,
    sources: ['generated_national'],
    ingredientCosts: [
      {
        ingredientId: 'soy_sauce',
        ingredient: 'Soy sauce',
        estimatedPrice: 8000,
      },
    ],
    generatedAt,
    updatedAt: generatedAt,
    expiresAt,
    sourceJobId: 'job_1',
    sourceUrl: 'https://example.com/recipe',
    schemaVersion: 1,
    ...overrides,
  };
}

function shoppingHistory(overrides = {}) {
  return {
    userId: 'alice',
    householdId: 'house_1',
    completedAt: serverTimestamp(),
    items: [
      {
        id: 'item_1',
        name: 'Soy sauce',
        quantity: '1 bottle',
        price: 18000,
        currency: 'IDR',
      },
    ],
    costSnapshotVersion: 1,
    costTotal: 18000,
    costCurrency: 'IDR',
    costItemCount: 1,
    costPricedItemCount: 1,
    ...overrides,
  };
}

function cookingHistory(overrides = {}) {
  return {
    userId: 'alice',
    householdId: 'house_1',
    recipeId: 'recipe_1',
    recipeTitle: 'Soy Sauce Chicken',
    completedAt: serverTimestamp(),
    pantryDeductions: [],
    pantryRestorations: [],
    pantryDeductionUndone: false,
    costSnapshotVersion: 1,
    costTotal: 16000,
    costCurrency: 'IDR',
    costPriceCount: 2,
    costMissingPriceCount: 1,
    costPerServing: 4000,
    costServings: 4,
    costGeneratedNational: true,
    ...overrides,
  };
}
