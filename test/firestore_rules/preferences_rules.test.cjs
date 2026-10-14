const fs = require('node:fs');
const path = require('node:path');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const { doc, setDoc, serverTimestamp } = require('firebase/firestore');

const projectId = 'slera-preferences-test';

describe('Preferences Firestore rules', function () {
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
  });

  after(async () => {
    await testEnv.cleanup();
  });

  function authed(uid) {
    return testEnv.authenticatedContext(uid).firestore();
  }

  it('allows skip payload (UserPersonalization.empty toMap)', async () => {
    const uid = 'bIjRV1FTCXMnnzYn18VDuMtzYbV2';
    const db = authed(uid);
    const skipData = {
      region: '',
      city: '',
      district: '',
      subdistrict: '',
      preferredVenueId: null,
      latitude: null,
      longitude: null,
      address: null,
      unitSystem: '',
      quantityDisplayStyle: 'fraction',
      currency: '',
      householdSize: 1,
      householdAudience: [],
      appliances: [],
      shoppingHabits: [],
      preferredStores: [],
      dietaryPreferences: [],
      foodProhibitions: [],
      allergies: [],
      cuisinePreferences: [],
      primaryGoals: [],
      mealFocus: [],
      customTags: [],
      isComplete: false,
      wasSkipped: true,
      wasSeen: true,
      updatedAt: serverTimestamp(),
    };

    await assertSucceeds(setDoc(doc(db, 'preferences', uid), skipData, { merge: true }));
  });

  it('allows full save payload', async () => {
    const uid = 'bIjRV1FTCXMnnzYn18VDuMtzYbV2';
    const db = authed(uid);
    const saveData = {
      region: 'Indonesia',
      city: 'Jakarta Selatan',
      district: 'Kebayoran Baru',
      subdistrict: 'Senayan',
      preferredVenueId: 'venue_123',
      latitude: -6.2088,
      longitude: 106.8456,
      address: 'Jl. Sudirman No. 1',
      unitSystem: 'Metric',
      quantityDisplayStyle: 'fraction',
      currency: 'IDR',
      householdSize: 2,
      householdAudience: ['Adults'],
      appliances: ['Stove', 'Oven'],
      shoppingHabits: ['Weekly'],
      preferredStores: ['Store A'],
      dietaryPreferences: ['Halal'],
      foodProhibitions: ['Pork'],
      allergies: ['Peanuts'],
      cuisinePreferences: ['Indonesian'],
      primaryGoals: ['Eat healthy'],
      mealFocus: ['Dinner'],
      customTags: ['Budget'],
      isComplete: true,
      wasSkipped: false,
      wasSeen: true,
      updatedAt: serverTimestamp(),
    };

    await assertSucceeds(setDoc(doc(db, 'preferences', uid), saveData, { merge: true }));
  });
});

