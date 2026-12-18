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
  getDoc,
  getDocs,
  increment,
  deleteDoc,
  query,
  setDoc,
  Timestamp,
  updateDoc,
  where,
  writeBatch,
} = require('firebase/firestore');

const projectId = 'slera-h5-rules-test';

describe('H5 Firestore data contract mismatch rules', function () {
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

  async function seed(pathValue, data) {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), pathValue), data);
    });
  }

  it('allows validated chat reply payloads and atomic room metadata updates', async () => {
    await seed('chat_rooms/room_1', chatRoom());
    await seed('chat_rooms/room_1/messages/original', chatMessage({
      senderId: 'bob',
      text: 'Can we cook this tonight?',
    }));

    const aliceDb = authed('alice');
    const batch = writeBatch(aliceDb);
    batch.set(
      doc(aliceDb, 'chat_rooms/room_1/messages/reply_1'),
      chatMessage({
        senderId: 'alice',
        text: 'Yes, after shopping.',
        replyToId: 'original',
        replyToText: 'Can we cook this tonight?',
        replyToSenderName: 'Bob',
      }),
    );
    batch.update(doc(aliceDb, 'chat_rooms/room_1'), {
      lastMessage: 'Yes, after shopping.',
      lastMessageTime: Timestamp.fromDate(new Date('2026-06-04T00:01:00Z')),
      'unreadCounts.alice': 0,
      'unreadCounts.bob': increment(1),
    });

    await assertSucceeds(batch.commit());
  });

  it('allows rich messages with audio, reactions, editing, and group room creation', async () => {
    const aliceDb = authed('alice');

    // Create group room
    const groupRoomRef = doc(aliceDb, 'chat_rooms/group_1');
    await assertSucceeds(setDoc(groupRoomRef, {
      isGroup: true,
      groupName: 'Sunday BBQ',
      groupAvatarUrl: null,
      adminUserIds: ['alice'],
      participantIds: ['alice', 'bob', 'charlie'],
      participantNames: {alice: 'Alice', bob: 'Bob', charlie: 'Charlie'},
      unreadCounts: {alice: 0, bob: 0, charlie: 0},
      lastMessage: 'Admin created group "Sunday BBQ"',
      lastMessageTime: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    }));

    // Send voice message in batch with unread increments
    const msgRef = doc(aliceDb, 'chat_rooms/group_1/messages/voice_msg');
    const batch = writeBatch(aliceDb);
    batch.set(msgRef, {
      senderId: 'alice',
      text: 'Voice message',
      type: 'voice',
      imageUrl: null,
      audioUrl: 'https://storage.example.com/voice.m4a',
      audioDurationSeconds: 15,
      timestamp: Timestamp.fromDate(new Date('2026-06-04T00:01:00Z')),
      isRead: false,
      recipeId: null,
      recipeTitle: null,
      replyToId: null,
      replyToText: null,
      replyToSenderName: null,
    });
    batch.update(groupRoomRef, {
      lastMessage: 'Voice message',
      lastMessageTime: Timestamp.fromDate(new Date('2026-06-04T00:01:00Z')),
      'unreadCounts.alice': 0,
      'unreadCounts.bob': increment(1),
      'unreadCounts.charlie': increment(1),
    });
    await assertSucceeds(batch.commit());

    // Bob reacts to Alice's message
    const bobDb = authed('bob');
    await assertSucceeds(updateDoc(doc(bobDb, 'chat_rooms/group_1/messages/voice_msg'), {
      reactions: {'👍': ['bob']},
    }));

    // Pin message and update room pin fields
    await assertSucceeds(updateDoc(doc(aliceDb, 'chat_rooms/group_1/messages/voice_msg'), {
      isPinned: true,
    }));
    await assertSucceeds(updateDoc(doc(aliceDb, 'chat_rooms/group_1'), {
      pinnedMessageId: 'voice_msg',
      pinnedMessageText: 'Voice message',
    }));

    // Typing status arrayUnion and arrayRemove
    await assertSucceeds(updateDoc(doc(aliceDb, 'chat_rooms/group_1'), {
      typingUserIds: ['alice'],
    }));
    await assertSucceeds(updateDoc(doc(aliceDb, 'chat_rooms/group_1'), {
      typingUserIds: [],
    }));
  });

  it('allows owner to manage notifications and read receipts', async () => {
    const aliceDb = authed('alice');
    const bobDb = authed('bob');

    // Create notification for alice
    const notifRef = doc(aliceDb, 'notifications/notif_1');
    await assertSucceeds(setDoc(notifRef, {
      userId: 'alice',
      title: 'New message',
      body: 'Bob sent you a recipe',
      type: 'chat',
      timestamp: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
      isRead: false,
      metadata: {roomId: 'room_1'},
    }));

    // Alice marks as read
    await assertSucceeds(updateDoc(notifRef, {
      isRead: true,
    }));

    // Alice reads her notification
    await assertSucceeds(getDoc(notifRef));

    // Bob cannot read or modify Alice's notification
    await assertFails(getDoc(doc(bobDb, 'notifications/notif_1')));
    await assertFails(updateDoc(doc(bobDb, 'notifications/notif_1'), {
      isRead: true,
    }));

    // Alice deletes her notification
    await assertSucceeds(deleteDoc(notifRef));
  });

  it('only allows public profile tier badges that match the private user tier', async () => {
    await seed('users/alice', privateUser({subscriptionTier: 'plus'}));

    const aliceDb = authed('alice');
    await assertSucceeds(setDoc(
      doc(aliceDb, 'users_public/alice'),
      publicProfile({subscriptionTier: 'plus'}),
    ));

    await assertFails(setDoc(
      doc(aliceDb, 'users_public/alice'),
      publicProfile({subscriptionTier: 'pro'}),
    ));
  });

  it('rejects chat replies to messages outside the room contract', async () => {
    await seed('chat_rooms/room_1', chatRoom());

    const aliceDb = authed('alice');
    await assertFails(
      setDoc(
        doc(aliceDb, 'chat_rooms/room_1/messages/reply_missing'),
        chatMessage({
          senderId: 'alice',
          text: 'Replying to nothing should fail.',
          replyToId: 'missing',
          replyToText: 'Missing',
          replyToSenderName: 'Bob',
        }),
      ),
    );
    await assertFails(
      setDoc(
        doc(aliceDb, 'chat_rooms/room_1/messages/reply_long'),
        chatMessage({
          senderId: 'alice',
          text: 'Too much quoted text should fail.',
          replyToText: 'x'.repeat(501),
        }),
      ),
    );
  });

  it('blocks client-created public imported recipes but allows private imports', async () => {
    const aliceDb = authed('alice');

    await assertFails(
      setDoc(
        doc(aliceDb, 'recipes/imported_public'),
        importedRecipe({
          id: 'imported_public',
          visibility: 'public',
        }),
      ),
    );
    await assertSucceeds(
      setDoc(
        doc(aliceDb, 'recipes/imported_private'),
        importedRecipe({
          id: 'imported_private',
          visibility: 'private',
        }),
      ),
    );
  });

  it('allows client-created public manual recipes', async () => {
    const aliceDb = authed('alice');
    await assertSucceeds(
      setDoc(
        doc(aliceDb, 'recipes/manual_public'),
        importedRecipe({
          id: 'manual_public',
          sourceType: 'manual',
          visibility: 'public',
        }),
      ),
    );
  });

  it('allows parser jobs to persist automatic import recipe ids', async () => {
    const aliceDb = authed('alice');
    const jobRef = doc(aliceDb, 'users/alice/recipe_imports/job_1');

    await assertSucceeds(
      setDoc(jobRef, recipeImportJob({id: 'job_1'})),
    );
    await assertSucceeds(
      updateDoc(jobRef, {
        status: 'importing',
        parsedRecipe: parsedRecipeSnapshot(),
        nationalPriceEstimates: [],
        priceEstimateSummary: {
          source: 'generated_national',
          priceCount: 0,
          totalCost: 0,
          currency: 'IDR',
        },
        updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:01:00Z')),
      }),
    );
    await assertSucceeds(
      updateDoc(jobRef, {
        status: 'imported',
        importedRecipeId: 'recipe_1',
        updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:02:00Z')),
      }),
    );
    await assertFails(
      setDoc(
        doc(aliceDb, 'users/bob/recipe_imports/job_2'),
        recipeImportJob({id: 'job_2', userId: 'bob'}),
      ),
    );
  });

  it('allows multi-recipe backup import parsedRecipes and importedRecipeIds while rejecting invalid schemas and createdAt mutations', async () => {
    const aliceDb = authed('alice');
    const bobDb = authed('bob');
    const jobRef = doc(aliceDb, 'users/alice/recipe_imports/job_backup');

    await assertSucceeds(
      setDoc(
        jobRef,
        recipeImportJob({
          id: 'job_backup',
          input: 'Backup: sunday.paprikarecipe',
          sourceUrl: null,
        }),
      ),
    );

    // Multi-recipe importing & imported updates with parsedRecipes + importedRecipeIds
    await assertSucceeds(
      updateDoc(jobRef, {
        status: 'importing',
        parsedRecipe: parsedRecipeSnapshot({title: 'Curry'}),
        parsedRecipes: [
          parsedRecipeSnapshot({title: 'Curry'}),
          parsedRecipeSnapshot({title: 'Toast'}),
        ],
        reusedExistingRecipe: false,
        updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:01:00Z')),
      }),
    );
    await assertSucceeds(
      updateDoc(jobRef, {
        status: 'imported',
        parsedRecipe: parsedRecipeSnapshot({title: 'Curry'}),
        parsedRecipes: [
          parsedRecipeSnapshot({title: 'Curry'}),
          parsedRecipeSnapshot({title: 'Toast'}),
        ],
        importedRecipeId: 'rec_1',
        importedRecipeIds: ['rec_1', 'rec_2'],
        reusedExistingRecipe: false,
        updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:02:00Z')),
      }),
    );

    // Extraneous unknown field rejected
    await assertFails(
      updateDoc(jobRef, {
        extraField: 'bad',
      }),
    );

    // Wrong element types rejected
    await assertFails(
      updateDoc(jobRef, {
        parsedRecipes: ['not-a-map'],
      }),
    );
    await assertFails(
      updateDoc(jobRef, {
        importedRecipeIds: [123],
      }),
    );
    await assertFails(
      updateDoc(jobRef, {
        importedRecipeIds: [''],
      }),
    );

    // Oversized lists (>100) rejected
    await assertFails(
      updateDoc(jobRef, {
        parsedRecipes: Array.from({length: 101}, (_, i) =>
          parsedRecipeSnapshot({title: `Dish ${i}`}),
        ),
      }),
    );
    await assertFails(
      updateDoc(jobRef, {
        importedRecipeIds: Array.from({length: 101}, (_, i) => `rec_${i}`),
      }),
    );

    // Immutable createdAt cannot be modified on update
    await assertFails(
      updateDoc(jobRef, {
        createdAt: Timestamp.fromDate(new Date('2026-06-05T00:00:00Z')),
      }),
    );

    // Cross-user write & userId spoofing rejected
    await assertFails(
      updateDoc(doc(bobDb, 'users/alice/recipe_imports/job_backup'), {
        status: 'error',
      }),
    );
    await assertFails(
      updateDoc(jobRef, {
        userId: 'bob',
      }),
    );
  });

  it('blocks direct client writes to parsed_cache to prevent cache poisoning', async () => {
    const aliceDb = authed('alice');
    const cacheHash = 'a'.repeat(64);

    await assertFails(
      setDoc(doc(aliceDb, `parsed_cache/${cacheHash}`), parsedRecipeSnapshot({
        sourceType: 'imported',
      })),
    );

    await assertFails(
      updateDoc(doc(aliceDb, `parsed_cache/${cacheHash}`), {
        title: 'Updated title',
      }),
    );
  });

  it('rejects malformed or client-side multi-recipe parsed_cache writes', async () => {
    const aliceDb = authed('alice');
    const validMultiHash = 'c'.repeat(64);
    const cachedAt = Timestamp.fromDate(new Date('2026-06-04T00:00:00Z'));
    const twoRecipes = [
      parsedRecipeSnapshot({title: 'Lamb Curry'}),
      parsedRecipeSnapshot({title: 'Garlic Naan'}),
    ];

    await assertFails(
      setDoc(
        doc(aliceDb, `parsed_cache/${validMultiHash}`),
        parsedRecipeSnapshot({
          sourceType: 'imported',
          recipes: twoRecipes,
          canonicalUrl: 'https://example.com/recipe',
          cachedAt,
        }),
      ),
    );
  });

  it('keeps legacy dailyAiUsage and lastQuotaReset read-only after user creation', async () => {
    await seed('users/alice', privateUser());

    const aliceDb = authed('alice');
    await assertSucceeds(
      updateDoc(doc(aliceDb, 'users/alice'), {
        displayName: 'Alice Updated',
      }),
    );
    await assertFails(
      updateDoc(doc(aliceDb, 'users/alice'), {
        dailyAiUsage: 2,
      }),
    );
    await assertFails(
      updateDoc(doc(aliceDb, 'users/alice'), {
        lastQuotaReset: Timestamp.fromDate(new Date('2026-06-05T00:00:00Z')),
      }),
    );
  });

  it('keeps community contribution review fields server-owned', async () => {
    const aliceDb = authed('alice');

    await assertSucceeds(
      setDoc(
        doc(aliceDb, 'product_mapping_contributions/map_1'),
        productMappingContribution(),
      ),
    );
    await assertFails(
      setDoc(
        doc(aliceDb, 'product_mapping_contributions/map_status'),
        productMappingContribution({status: 'accepted'}),
      ),
    );

    await assertSucceeds(
      setDoc(
        doc(aliceDb, 'ingredient_price_contributions/price_1'),
        priceContribution(),
      ),
    );
    await assertSucceeds(
      setDoc(
        doc(aliceDb, 'ingredient_price_contributions/price_with_venue'),
        priceContribution({
          venueId: 'id_bali_denpasar_pasar_badung',
          storeChain: 'pasar_badung',
          receiptId: 'rcpt_12345',
          provenanceKind: 'receipt',
          storeType: 'minimarket',
          receiptTimestamp: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
        }),
      ),
    );
    await assertFails(
      setDoc(
        doc(aliceDb, 'ingredient_price_contributions/price_status'),
        priceContribution({
          status: 'accepted',
          fingerprint: 'alice_rice_today',
          points: 10,
        }),
      ),
    );
  });

  it('keeps canonical food graph writes server-owned', async () => {
    const aliceDb = authed('alice');

    await assertFails(
      setDoc(doc(aliceDb, 'ingredients/rice'), ingredientDocument()),
    );
    await assertFails(
      setDoc(
        doc(aliceDb, 'ingredients_canonical/rice'),
        ingredientDocument(),
      ),
    );
    await assertFails(
      setDoc(
        doc(aliceDb, 'products_canonical/indomie_goreng'),
        productCanonicalDocument(),
      ),
    );
    await assertFails(
      setDoc(
        doc(aliceDb, 'venues/id_bali_denpasar_pasar_badung'),
        { venueName: 'Test Market' },
      ),
    );
    await assertSucceeds(
      getDoc(doc(aliceDb, 'venues/id_bali_denpasar_pasar_badung')),
    );
    await assertSucceeds(
      setDoc(
        doc(aliceDb, 'product_mapping_contributions/map_allowed'),
        productMappingContribution(),
      ),
    );
  });

  it('accepts only known report reasons for moderation queues', async () => {
    const aliceDb = authed('alice');

    await assertSucceeds(
      setDoc(doc(aliceDb, 'reports/report_1'), report()),
    );
    await assertFails(
      setDoc(
        doc(aliceDb, 'reports/report_bad_reason'),
        report({reason: 'make_this_go_viral'}),
      ),
    );
  });

  it('allows reporters and admins to read own reports while denying non-reporters and mutations', async () => {
    await seed('reports/report_alice', report({reporterId: 'alice'}));
    await seed('reports/report_bob', report({reporterId: 'bob'}));

    const aliceDb = authed('alice');
    const bobDb = authed('bob');
    const adminDb = testEnv
      .authenticatedContext('moderator', {admin: true})
      .firestore();
    const unauthDb = testEnv.unauthenticatedContext().firestore();

    await assertSucceeds(getDoc(doc(aliceDb, 'reports/report_alice')));
    await assertSucceeds(
      getDocs(
        query(collection(aliceDb, 'reports'), where('reporterId', '==', 'alice')),
      ),
    );
    await assertSucceeds(getDoc(doc(adminDb, 'reports/report_alice')));

    await assertFails(getDoc(doc(bobDb, 'reports/report_alice')));
    await assertFails(
      getDocs(
        query(collection(bobDb, 'reports'), where('reporterId', '==', 'alice')),
      ),
    );
    await assertFails(getDocs(collection(bobDb, 'reports')));
    await assertFails(getDoc(doc(unauthDb, 'reports/report_alice')));

    await assertFails(
      updateDoc(doc(aliceDb, 'reports/report_alice'), {status: 'resolved'}),
    );
    await assertFails(deleteDoc(doc(aliceDb, 'reports/report_alice')));
  });

  it('allows users to read their own AI credit period before account bootstrap', async () => {
    const aliceDb = authed('alice');
    const bobDb = authed('bob');

    await assertSucceeds(
      getDocs(collection(aliceDb, 'ai_credit_accounts/user_alice/periods')),
    );
    await assertFails(
      getDocs(collection(bobDb, 'ai_credit_accounts/user_alice/periods')),
    );
  });

  it('allows users to read their own AI credit account doc before bootstrap while denying others', async () => {
    const aliceDb = authed('alice');
    const bobDb = authed('bob');
    const unauthDb = testEnv.unauthenticatedContext().firestore();

    await assertSucceeds(
      getDoc(doc(aliceDb, 'ai_credit_accounts/user_alice')),
    );
    await assertFails(
      getDoc(doc(bobDb, 'ai_credit_accounts/user_alice')),
    );
    await assertFails(
      getDoc(doc(unauthDb, 'ai_credit_accounts/user_alice')),
    );
    await assertFails(
      getDoc(doc(aliceDb, 'ai_credit_accounts/user_bob')),
    );
    await assertFails(
      getDoc(doc(aliceDb, 'ai_credit_accounts/household_hh_missing')),
    );
  });

  it('allows idempotent owner updates to recipe action docs', async () => {
    await seed('recipes/recipe_1', publicRecipe());
    await seed('recipes/recipe_1/likes/alice', {
      userId: 'alice',
      recipeId: 'recipe_1',
      createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    });

    const aliceDb = authed('alice');

    await assertSucceeds(
      setDoc(doc(aliceDb, 'recipes/recipe_1/likes/alice'), {
        userId: 'alice',
        recipeId: 'recipe_1',
        createdAt: Timestamp.fromDate(new Date('2026-06-04T00:01:00Z')),
      }),
    );
    await assertFails(
      setDoc(doc(aliceDb, 'recipes/recipe_1/likes/bob'), {
        userId: 'bob',
        recipeId: 'recipe_1',
        createdAt: Timestamp.fromDate(new Date('2026-06-04T00:01:00Z')),
      }),
    );
  });

  it('allows private household shopping writes with self-healing parent summary fields', async () => {
    const aliceDb = authed('alice');
    const listRef = doc(aliceDb, 'shopping_lists/private_alice');
    const itemRef = doc(aliceDb, 'shopping_lists/private_alice/items/item_rice');

    const batch = writeBatch(aliceDb);
    batch.set(
      listRef,
      shoppingListSummaryTouch({householdId: 'private_alice'}),
      {merge: true},
    );
    batch.set(itemRef, shoppingItem({id: 'item_rice', name: 'rice'}));

    await assertSucceeds(batch.commit());
  });

  it('lets migrated private shopping summaries heal missing count fields', async () => {
    await seed('shopping_lists/private_alice', {
      householdId: 'private_alice',
      lastActorId: 'alice',
      updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    });

    const aliceDb = authed('alice');
    await assertSucceeds(
      setDoc(
        doc(aliceDb, 'shopping_lists/private_alice'),
        shoppingListSummaryTouch({householdId: 'private_alice'}),
        {merge: true},
      ),
    );
  });

  it('allows real household members to add, update, and delete shopping items', async () => {
    await seed('households/household_1', {
      ownerId: 'alice',
      memberIds: ['alice', 'bob'],
      name: 'Shared Kitchen',
      updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    });

    const bobDb = authed('bob');
    const listRef = doc(bobDb, 'shopping_lists/household_1');
    const itemRef = doc(bobDb, 'shopping_lists/household_1/items/item_egg');

    await assertSucceeds(
      setDoc(
        listRef,
        shoppingListSummary({
          householdId: 'household_1',
          actorId: 'bob',
          itemCount: 1,
        }),
      ),
    );
    await assertSucceeds(
      setDoc(itemRef, shoppingItem({id: 'item_egg', name: 'egg'})),
    );
    await assertSucceeds(
      updateDoc(itemRef, {
        isChecked: true,
        pantrySynced: false,
      }),
    );
    await assertSucceeds(deleteDoc(itemRef));
  });

  it('blocks non-members from writing another household shopping list', async () => {
    await seed('households/household_1', {
      ownerId: 'alice',
      memberIds: ['alice'],
      name: 'Private Kitchen',
      updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    });

    const bobDb = authed('bob');
    await assertFails(
      setDoc(
        doc(bobDb, 'shopping_lists/household_1'),
        shoppingListSummary({
          householdId: 'household_1',
          actorId: 'bob',
          itemCount: 1,
        }),
      ),
    );
    await assertFails(
      setDoc(
        doc(bobDb, 'shopping_lists/household_1/items/item_rice'),
        shoppingItem({id: 'item_rice', name: 'rice'}),
      ),
    );
  });

  it('allows signed-in users to manage their own cooking plans', async () => {
    const aliceDb = authed('alice');

    // Test with null fields
    const planDataNulls = {
      recipeId: 'recipe_1',
      type: 'dinner',
      plannedAt: Timestamp.fromDate(new Date()),
      plannedFor: null,
      servings: 4,
      leftoversPlanned: false,
      leftoverServings: 0,
      householdId: 'private_alice',
      assigneeIds: ['alice'],
      budgetTarget: null,
      currency: 'IDR',
      generatedShoppingGroupId: null,
      shoppingGroupStatus: 'not_generated',
      createdBy: 'alice',
      updatedAt: Timestamp.fromDate(new Date()),
      source: 'manual',
      trustSummary: {},
    };

    await assertSucceeds(
      setDoc(
        doc(aliceDb, 'users/alice/cooking_plans/recipe_1'),
        planDataNulls
      )
    );

    // Test with invalid householdId
    const planDataBadHousehold = {
      ...planDataNulls,
      householdId: 'household_nonexistent',
    };

    await assertFails(
      setDoc(
        doc(aliceDb, 'users/alice/cooking_plans/recipe_1'),
        planDataBadHousehold
      )
    );
  });

  it('maintains repostsCount server-only integrity across recipes and video_posts', async () => {
    await seed('recipes/recipe_1', publicRecipe({authorId: 'alice', repostsCount: 4}));
    await seed('video_posts/post_1', {
      userId: 'alice',
      creatorId: 'alice',
      title: 'Quick Pasta',
      caption: 'Five minutes',
      videoUrl: 'https://firebasestorage.googleapis.com/v0/b/sleraapp/o/clip.mp4',
      status: 'approved',
      viewsCount: 10,
      likesCount: 2,
      repostsCount: 3,
      createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    });

    const aliceDb = authed('alice');

    // Author can update non-aggregate fields when repostsCount already exists.
    await assertSucceeds(
      setDoc(
        doc(aliceDb, 'recipes/recipe_1'),
        publicRecipe({
          id: 'recipe_1',
          authorId: 'alice',
          title: 'Updated Public Recipe',
          repostsCount: 4,
        }),
      ),
    );

    // Client cannot create a recipe with repostsCount or tamper with repostsCount.
    await assertFails(
      setDoc(
        doc(aliceDb, 'recipes/recipe_spoof'),
        publicRecipe({
          id: 'recipe_spoof',
          authorId: 'alice',
          repostsCount: 5,
        }),
      ),
    );
    await assertFails(
      updateDoc(doc(aliceDb, 'recipes/recipe_1'), {repostsCount: 99}),
    );

    // Client cannot create video_posts with non-zero repostsCount or tamper existing count.
    await assertFails(
      setDoc(doc(aliceDb, 'video_posts/post_bad'), {
        userId: 'alice',
        creatorId: 'alice',
        title: 'Spoofed Repost Count',
        videoUrl: 'https://firebasestorage.googleapis.com/v0/b/sleraapp/o/bad.mp4',
        status: 'pending_review',
        viewsCount: 0,
        likesCount: 0,
        repostsCount: 2,
      }),
    );
    await assertSucceeds(
      updateDoc(doc(aliceDb, 'video_posts/post_1'), {caption: 'Updated caption'}),
    );
    await assertFails(
      updateDoc(doc(aliceDb, 'video_posts/post_1'), {repostsCount: 4}),
    );
  });

  it('allows owner active cooking sessions with optional startedAt while rejecting invalid types, extra fields, and non-owners', async () => {
    const aliceDb = authed('alice');
    const bobDb = authed('bob');
    const sessionRef = doc(aliceDb, 'users/alice/active_cooking_sessions/recipe_1');
    const bobSessionRef = doc(bobDb, 'users/alice/active_cooking_sessions/recipe_1');
    const startedAt = Timestamp.fromDate(new Date('2026-06-04T00:00:00Z'));

    // Owner create with startedAt Timestamp (matching RecipeCookingState.toMap())
    await assertSucceeds(
      setDoc(
        sessionRef,
        activeCookingSession({
          recipeId: 'recipe_1',
          startedAt,
        }),
      ),
    );

    // Owner update with startedAt Timestamp
    await assertSucceeds(
      updateDoc(sessionRef, {
        currentStepIndex: 1,
        startedAt,
        updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:05:00Z')),
      }),
    );

    // Owner create and update with startedAt: null
    const nullSessionRef = doc(
      aliceDb,
      'users/alice/active_cooking_sessions/recipe_null',
    );
    await assertSucceeds(
      setDoc(
        nullSessionRef,
        activeCookingSession({
          recipeId: 'recipe_null',
          startedAt: null,
        }),
      ),
    );
    await assertSucceeds(
      updateDoc(nullSessionRef, {
        currentStepIndex: 2,
        startedAt: null,
      }),
    );

    // Owner create and update with omitted startedAt
    const omittedSessionRef = doc(
      aliceDb,
      'users/alice/active_cooking_sessions/recipe_omitted',
    );
    const omittedPayload = activeCookingSession({recipeId: 'recipe_omitted'});
    delete omittedPayload.startedAt;
    await assertSucceeds(setDoc(omittedSessionRef, omittedPayload));
    await assertSucceeds(
      updateDoc(omittedSessionRef, {
        currentStepIndex: 1,
      }),
    );

    // Owner DENIED when startedAt is invalid type (string or number)
    await assertFails(
      setDoc(
        doc(aliceDb, 'users/alice/active_cooking_sessions/recipe_bad_str'),
        activeCookingSession({
          recipeId: 'recipe_bad_str',
          startedAt: '2026-06-04T00:00:00Z',
        }),
      ),
    );
    await assertFails(
      updateDoc(sessionRef, {
        startedAt: 1770000000000,
      }),
    );

    // Owner DENIED when an unallowed field is included on create or update
    await assertFails(
      setDoc(
        doc(aliceDb, 'users/alice/active_cooking_sessions/recipe_extra'),
        activeCookingSession({
          recipeId: 'recipe_extra',
          extraField: 'unexpected',
        }),
      ),
    );
    await assertFails(
      updateDoc(sessionRef, {
        extraField: 'unexpected',
      }),
    );

    // Non-owner signed-in user DENIED read and write
    await assertFails(getDoc(bobSessionRef));
    await assertFails(
      setDoc(
        bobSessionRef,
        activeCookingSession({
          recipeId: 'recipe_1',
          startedAt,
        }),
      ),
    );
    await assertFails(
      updateDoc(bobSessionRef, {
        currentStepIndex: 2,
      }),
    );
    await assertFails(deleteDoc(bobSessionRef));
  });

  it('validates optional Recipe.nutrition maps on create and update', async () => {
    const aliceDb = authed('alice');
    const recipeRef = doc(aliceDb, 'recipes/manual_nutrition_1');
    const validNutrition = {
      calories: 480,
      protein: 32.5,
      carbohydrates: 44,
      fat: 18,
      saturatedFat: null,
      fiber: 6.5,
      sugar: 5,
      sodium: 620,
      nutriScore: 'b',
      novaGroup: 2,
      ecoScore: 'a',
      servingSize: '1 bowl (320g)',
      basis: 'per_serving',
      source: 'ai_estimate',
      confidence: 'medium',
    };

    // Valid nutrition map on create
    await assertSucceeds(
      setDoc(
        recipeRef,
        importedRecipe({
          id: 'manual_nutrition_1',
          sourceType: 'manual',
          visibility: 'public',
          nutrition: validNutrition,
        }),
      ),
    );

    // Valid nutrition update (including null optional fields and manual source)
    await assertSucceeds(
      updateDoc(recipeRef, {
        nutrition: {
          calories: 510,
          protein: 35,
          carbohydrates: 45,
          fat: 19,
          fiber: null,
          sodium: null,
          basis: 'per_serving',
          source: 'manual',
          confidence: 'high',
        },
      }),
    );

    // Valid update clearing nutrition to null
    await assertSucceeds(
      updateDoc(recipeRef, {
        nutrition: null,
      }),
    );

    // Reject unknown keys inside nutrition map
    await assertFails(
      setDoc(
        doc(aliceDb, 'recipes/manual_nutrition_unknown_key'),
        importedRecipe({
          id: 'manual_nutrition_unknown_key',
          sourceType: 'manual',
          visibility: 'public',
          nutrition: {
            ...validNutrition,
            cholesterol: 45,
          },
        }),
      ),
    );

    // Reject out-of-range calories (negative or > 100000)
    await assertFails(
      updateDoc(recipeRef, {
        nutrition: {
          calories: -10,
          protein: 10,
          carbohydrates: 20,
          fat: 5,
        },
      }),
    );
    await assertFails(
      updateDoc(recipeRef, {
        nutrition: {
          calories: 100001,
          protein: 10,
          carbohydrates: 20,
          fat: 5,
        },
      }),
    );

    // Reject invalid enums (basis, source, confidence, nutriScore)
    await assertFails(
      updateDoc(recipeRef, {
        nutrition: {
          ...validNutrition,
          basis: 'per_cup',
        },
      }),
    );
    await assertFails(
      updateDoc(recipeRef, {
        nutrition: {
          ...validNutrition,
          source: 'random_blog',
        },
      }),
    );
    await assertFails(
      updateDoc(recipeRef, {
        nutrition: {
          ...validNutrition,
          confidence: 'certain',
        },
      }),
    );
    await assertFails(
      updateDoc(recipeRef, {
        nutrition: {
          ...validNutrition,
          nutriScore: 'unknown',
        },
      }),
    );
  });
});

function chatRoom() {
  return {
    participantIds: ['alice', 'bob'],
    participantNames: {
      alice: 'Alice',
      bob: 'Bob',
    },
    unreadCounts: {
      alice: 0,
      bob: 0,
    },
    lastMessageTime: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
  };
}

function chatMessage(overrides = {}) {
  return {
    senderId: 'alice',
    text: 'Hello',
    type: 'text',
    timestamp: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    isRead: false,
    ...overrides,
  };
}

function importedRecipe(overrides = {}) {
  return {
    id: 'imported_private',
    title: 'Imported Test Recipe',
    description: '',
    ingredients: [],
    steps: [],
    authorId: 'alice',
    createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    servings: 1,
    sourceType: 'imported',
    sourceUrl: 'https://example.com/imported-recipe',
    sourceAuthor: 'Example',
    originalLanguage: 'en',
    visibility: 'private',
    ...overrides,
  };
}

function publicRecipe(overrides = {}) {
  return importedRecipe({
    id: 'recipe_1',
    authorId: 'bob',
    sourceType: 'manual',
    visibility: 'public',
    ...overrides,
  });
}

function privateUser(overrides = {}) {
  return {
    email: 'alice@example.com',
    username: 'alice',
    displayName: 'Alice',
    createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    dailyAiUsage: 0,
    lastQuotaReset: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    subscriptionTier: 'free',
    currentHouseholdId: 'private_alice',
    ...overrides,
  };
}

function publicProfile(overrides = {}) {
  return {
    username: 'alice',
    displayName: 'Alice',
    updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    ...overrides,
  };
}

function productMappingContribution(overrides = {}) {
  return {
    productId: 'indomie_goreng',
    name: 'indomie goreng',
    ingredientId: 'instant_noodles',
    userId: 'alice',
    createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    ...overrides,
  };
}

function priceContribution(overrides = {}) {
  return {
    ingredientId: 'rice',
    ingredient: 'Rice',
    region: 'Indonesia',
    city: 'Jakarta',
    price: 15000,
    unit: 'kg',
    currency: 'IDR',
    storeName: 'Pasar Minggu',
    storeType: 'traditional_market',
    userId: 'alice',
    createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    ...overrides,
  };
}

function ingredientDocument(overrides = {}) {
  return {
    name: 'Rice',
    localizedNames: {en: 'Rice', id: 'Beras'},
    aliases: ['rice', 'beras'],
    category: 'Pantry',
    storageType: 'Dry',
    shelfLifeDays: 365,
    defaultUnit: 'kg',
    allergenTags: [],
    dietaryTags: [],
    createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    ...overrides,
  };
}

function productCanonicalDocument(overrides = {}) {
  return {
    name: 'indomie goreng',
    ingredientId: 'instant_noodles',
    aliases: ['indomie goreng'],
    brand: 'Indomie',
    barcode: '8994963000017',
    createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    ...overrides,
  };
}

function recipeImportJob(overrides = {}) {
  return {
    id: 'job_1',
    userId: 'alice',
    input: 'https://example.com/recipe',
    sourceUrl: 'https://example.com/recipe',
    status: 'checkingDuplicate',
    createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    error: null,
    ...overrides,
  };
}

function parsedRecipeSnapshot(overrides = {}) {
  return {
    title: 'Lamb Curry',
    description: 'A lamb recipe.',
    ingredients: [
      {
        id: 'ing_1',
        name: 'lamb shoulder',
        displayName: '500 g lamb shoulder',
        quantity: 500,
        unit: 'g',
        note: null,
        ingredientId: 'lamb_shoulder',
      },
    ],
    steps: [
      {
        index: 0,
        instruction: 'Brown the lamb.',
        timers: [],
        imageUrls: ['https://example.com/lamb-1600.jpg'],
        videoUrls: [],
        videoTimestamp: null,
      },
    ],
    servings: 4,
    sourceUrl: 'https://example.com/recipe',
    sourceAuthor: 'Example Kitchen',
    originalLanguage: 'en',
    tags: ['main dish', 'lamb'],
    imageUrls: [],
    mainImageUrl: 'https://example.com/lamb.jpg',
    thumbnailUrl: null,
    hardware: [],
    originRegion: 'Indonesia',
    ...overrides,
  };
}

function report(overrides = {}) {
  return {
    reporterId: 'alice',
    contentId: 'recipe_1',
    contentType: 'recipe',
    reason: 'False Information',
    details: 'Ingredient amounts look unsafe.',
    status: 'pending',
    createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    ...overrides,
  };
}

function shoppingListSummary({
  householdId = 'private_alice',
  actorId = 'alice',
  itemCount = 0,
  checkedCount = 0,
} = {}) {
  return {
    householdId,
    itemCount,
    checkedCount,
    lastActorId: actorId,
    updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
  };
}

function shoppingListSummaryTouch({
  householdId = 'private_alice',
  actorId = 'alice',
} = {}) {
  return {
    householdId,
    itemCount: increment(0),
    checkedCount: increment(0),
    lastActorId: actorId,
    updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
  };
}

function shoppingItem(overrides = {}) {
  return {
    id: 'item_rice',
    name: 'rice',
    quantity: '1 kg',
    quantityValue: 1,
    quantityUnit: 'kg',
    quantityIntent: 'measured',
    recipeNeededQuantityValue: 0,
    recipeNeededQuantityUnit: '',
    recipeNeededQuantityLabel: '',
    category: 'Pantry',
    storageType: 'Pantry',
    isChecked: false,
    pantrySynced: false,
    createdAt: 1770000000000,
    recipeId: null,
    recipeTitle: null,
    price: null,
    currency: 'IDR',
    warning: null,
    ingredientId: 'rice',
    needsMapping: false,
    city: null,
    district: null,
    subdistrict: null,
    ...overrides,
  };
}

function activeCookingSession(overrides = {}) {
  return {
    recipeId: 'recipe_1',
    currentStepIndex: 0,
    timers: [
      {
        id: 'step_0_timer_0',
        duration: 300,
        remaining: 300,
        isRunning: false,
        startTime: null,
        remainingAtStart: null,
      },
    ],
    checkedIngredients: ['ing_1'],
    adjustedQuantities: {ing_1: 500},
    updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    startedAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
    alarmActive: false,
    handsFreeMode: false,
    largeTypeMode: false,
    recipeSnapshotVersion: 1,
    recipeSnapshot: {
      id: 'recipe_1',
      title: 'Lamb Curry',
    },
    ...overrides,
  };
}
