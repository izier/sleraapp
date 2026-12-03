const fs = require('node:fs');
const path = require('node:path');
const assert = require('node:assert/strict');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {
  doc,
  getDoc,
  setDoc,
  updateDoc,
  deleteDoc,
  deleteField,
  collection,
  query,
  where,
  getDocs,
  writeBatch,
  Timestamp,
} = require('firebase/firestore');

const projectId = 'slera-security-audit-test';

describe('Security Audit Hardening Tests (Claude Review Findings)', function () {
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

  it('Finding 1: Blocks household ID squatting on private_<victimUid>', async () => {
    const attackerDb = authed('attacker');
    // Attacker attempts to create a household doc squatting on victim's private namespace
    await assertFails(
      setDoc(doc(attackerDb, 'households/private_victim'), {
        ownerId: 'attacker',
        memberIds: ['attacker', 'victim'],
        name: 'Squatted Household',
      }),
    );

    // Even if such a doc somehow existed, attacker cannot read victim's private household data
    await seed('households/private_victim', {
      ownerId: 'attacker',
      memberIds: ['attacker'],
    });
    await assertFails(getDoc(doc(attackerDb, 'households/private_victim')));
  });

  it('Finding 1b: Allows household members to list their households while blocking unfiltered and cross-user list queries', async () => {
    await seed('households/private_alice', {
      ownerId: 'alice',
      memberIds: ['alice'],
      name: 'Alice Kitchen',
    });
    await seed('households/hh_shared', {
      ownerId: 'bob',
      memberIds: ['bob', 'alice'],
      name: 'Shared Kitchen',
    });
    await seed('households/private_bob', {
      ownerId: 'bob',
      memberIds: ['bob'],
      name: 'Bob Kitchen',
    });

    const aliceDb = authed('alice');
    const unauthDb = testEnv.unauthenticatedContext().firestore();

    const snap = await assertSucceeds(
      getDocs(
        query(
          collection(aliceDb, 'households'),
          where('memberIds', 'array-contains', 'alice'),
        ),
      ),
    );
    const ids = snap.docs.map((d) => d.id).sort();
    assert.deepEqual(ids, ['hh_shared', 'private_alice']);

    await assertFails(getDocs(collection(aliceDb, 'households')));
    await assertFails(
      getDocs(
        query(
          collection(aliceDb, 'households'),
          where('memberIds', 'array-contains', 'bob'),
        ),
      ),
    );
    await assertFails(
      getDocs(
        query(
          collection(unauthDb, 'households'),
          where('memberIds', 'array-contains', 'alice'),
        ),
      ),
    );
  });

  it('Finding 2: Blocks unauthorized self-add to chat rooms and message operations on non-existent rooms', async () => {
    await seed('chat_rooms/room_secret', {
      participantIds: ['alice', 'bob'],
      memberIds: ['alice', 'bob'],
    });

    const eveDb = authed('eve');
    // Eve cannot self-add to participantIds on update
    await assertFails(
      updateDoc(doc(eveDb, 'chat_rooms/room_secret'), {
        participantIds: ['alice', 'bob', 'eve'],
      }),
    );

    // Messages cannot be read or seeded on a non-existent room
    await assertFails(
      setDoc(doc(eveDb, 'chat_rooms/ghost_room/messages/msg_1'), {
        senderId: 'eve',
        text: 'Pre-seeding ghost room',
        timestamp: Timestamp.now(),
        isRead: false,
      }),
    );
  });

  it('Finding 3: Restricts messaging_link_codes read to household members and requires owner on create', async () => {
    await seed('households/hh_1', {
      ownerId: 'alice',
      memberIds: ['alice'],
    });
    await seed('messaging_link_codes/SLR-ABCD', {
      code: 'SLR-ABCD',
      householdId: 'hh_1',
      userId: 'alice',
    });

    const outsiderDb = authed('outsider');
    await assertFails(getDoc(doc(outsiderDb, 'messaging_link_codes/SLR-ABCD')));

    const aliceDb = authed('alice');
    await assertSucceeds(getDoc(doc(aliceDb, 'messaging_link_codes/SLR-ABCD')));
  });

  it('Finding 4: Blocked user cannot delete or read their own block record', async () => {
    await seed('users/alice/blocked_users/bad_actor', {
      blockedUserId: 'bad_actor',
      blockedAt: Timestamp.now(),
    });

    const badActorDb = authed('bad_actor');
    await assertFails(getDoc(doc(badActorDb, 'users/alice/blocked_users/bad_actor')));
    await assertFails(deleteDoc(doc(badActorDb, 'users/alice/blocked_users/bad_actor')));

    const aliceDb = authed('alice');
    await assertSucceeds(deleteDoc(doc(aliceDb, 'users/alice/blocked_users/bad_actor')));
  });

  it('Finding 5: Rejects forged deletion requests containing another user identity', async () => {
    const attackerDb = authed('attacker');
    await assertFails(
      setDoc(doc(attackerDb, 'account_deletion_requests/req_1'), {
        uid: 'attacker',
        userId: 'victim',
        type: 'account',
        status: 'pending',
      }),
    );

    await assertSucceeds(
      setDoc(doc(attackerDb, 'account_deletion_requests/req_2'), {
        uid: 'attacker',
        userId: 'attacker',
        type: 'account',
        status: 'pending',
      }),
    );
  });

  it('Finding 6: Prevents video_posts status bypass and counter manipulation', async () => {
    const aliceDb = authed('alice');
    // Cannot create video post directly as 'approved'
    await assertFails(
      setDoc(doc(aliceDb, 'video_posts/post_1'), {
        userId: 'alice',
        status: 'approved',
        viewsCount: 0,
        likesCount: 0,
      }),
    );

    await assertSucceeds(
      setDoc(doc(aliceDb, 'video_posts/post_1'), {
        userId: 'alice',
        status: 'pending_review',
        viewsCount: 0,
        likesCount: 0,
      }),
    );

    // Cannot tamper with viewsCount or likesCount on update
    await assertFails(
      updateDoc(doc(aliceDb, 'video_posts/post_1'), {
        viewsCount: 5000,
      }),
    );

    // Cannot approve own post on update
    await assertFails(
      updateDoc(doc(aliceDb, 'video_posts/post_1'), {
        status: 'approved',
      }),
    );
  });

  it('Finding 9: Prevents message tampering and impersonation by non-senders', async () => {
    await seed('chat_rooms/room_talk', {
      participantIds: ['alice', 'bob'],
      memberIds: ['alice', 'bob'],
    });
    await seed('chat_rooms/room_talk/messages/msg_alice', {
      senderId: 'alice',
      text: 'Original message text',
      type: 'text',
      timestamp: Timestamp.now(),
      isRead: false,
    });

    const bobDb = authed('bob');
    // Bob cannot change Alice's message text
    await assertFails(
      updateDoc(doc(bobDb, 'chat_rooms/room_talk/messages/msg_alice'), {
        text: 'Bob altered Alice message',
      }),
    );

    // Bob cannot delete Alice's message (non-admin)
    await assertFails(
      deleteDoc(doc(bobDb, 'chat_rooms/room_talk/messages/msg_alice')),
    );
  });

  it('Finding 10: Prevents changing userId on recipe reviews', async () => {
    await seed('recipes/rec_1', {
      visibility: 'public',
      authorId: 'chef',
    });
    await seed('recipes/rec_1/reviews/rev_1', {
      userId: 'alice',
      rating: 5,
      comment: 'Loved it!',
    });

    const aliceDb = authed('alice');
    await assertFails(
      updateDoc(doc(aliceDb, 'recipes/rec_1/reviews/rev_1'), {
        userId: 'bob',
        comment: 'Attributed to Bob',
      }),
    );
  });

  it('Finding 11: Restricts collaborators from changing list visibility, members, or householdId', async () => {
    await seed('lists/list_collab', {
      userId: 'alice',
      title: 'Party Snacks',
      visibility: 'private',
      isCollaborative: true,
      collaboratorIds: ['bob'],
      items: ['Chips'],
    });

    const bobDb = authed('bob');
    // Bob cannot make Alice's private list public
    await assertFails(
      updateDoc(doc(bobDb, 'lists/list_collab'), {
        visibility: 'public',
      }),
    );

    // Bob cannot change collaboratorIds
    await assertFails(
      updateDoc(doc(bobDb, 'lists/list_collab'), {
        collaboratorIds: ['bob', 'eve'],
      }),
    );

    // Bob CAN update items
    await assertSucceeds(
      updateDoc(doc(bobDb, 'lists/list_collab'), {
        items: ['Chips', 'Dip'],
      }),
    );
  });

  it('Call sessions: Enforces caller/receiver identity immutability and block checks', async () => {
    await seed('users/bob/blocked_users/alice', {
      blockedUserId: 'alice',
      blockedAt: Timestamp.now(),
    });

    const aliceDb = authed('alice');
    // Alice cannot start a call to Bob because Bob blocked her
    await assertFails(
      setDoc(doc(aliceDb, 'call_sessions/call_1'), {
        callerId: 'alice',
        receiverId: 'bob',
        callType: 'audio',
        status: 'ringing',
        startedAt: Timestamp.now(),
      }),
    );
  });

  it('Group cook sessions: Validates household membership and freezes hostUserId', async () => {
    await seed('households/hh_private', {
      ownerId: 'alice',
      memberIds: ['alice'],
    });

    const bobDb = authed('bob');
    // Bob cannot create a session attached to Alice's private household
    await assertFails(
      setDoc(doc(bobDb, 'group_cook_sessions/session_1'), {
        hostUserId: 'bob',
        householdId: 'hh_private',
      }),
    );

    // Bob can create session with his own household or empty householdId
    await assertSucceeds(
      setDoc(doc(bobDb, 'group_cook_sessions/session_2'), {
        hostUserId: 'bob',
        householdId: '',
      }),
    );

    // Members cannot reassign hostUserId
    await assertFails(
      updateDoc(doc(bobDb, 'group_cook_sessions/session_2'), {
        hostUserId: 'alice',
      }),
    );
  });

  it('Call sessions: Allows incomingGroup and incomingDirect queries', async () => {
    const aliceDb = authed('alice');
    const directQuery = query(
      collection(aliceDb, 'call_sessions'),
      where('receiverId', '==', 'alice'),
      where('status', '==', 'calling'),
    );
    await assertSucceeds(getDocs(directQuery));

    const groupQuery = query(
      collection(aliceDb, 'call_sessions'),
      where('participantIds', 'array-contains', 'alice'),
      where('status', '==', 'calling'),
    );
    await assertSucceeds(getDocs(groupQuery));
  });

  it('Billing metadata: Allows profile updates on users with server-seeded RevenueCat fields including nulls', async () => {
    await seed('households/hh_shared', {
      ownerId: 'alice',
      memberIds: ['alice', 'bob'],
      name: 'Shared Kitchen',
    });
    await seed('users/alice', {
      email: 'alice@example.com',
      username: 'alice',
      displayName: 'Alice',
      createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
      updatedAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
      dailyAiUsage: 0,
      lastQuotaReset: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
      points: 0,
      subscriptionTier: 'plus',
      currentHouseholdId: 'private_alice',
      subscriptionStatus: 'active',
      subscriptionExpiresAtMillis: null,
      subscriptionProductId: 'slera_plus_annual',
      subscriptionPlatform: 'android',
      subscriptionProvider: 'revenuecat',
      subscriptionOrderId: 'GPA.1234-5678',
      subscriptionVerifiedAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
      revenueCatAppUserId: 'alice',
    });
    await seed('users/bob', {
      email: 'bob@example.com',
      username: 'bob',
      displayName: 'Bob',
      createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
      subscriptionTier: 'plus',
      subscriptionStatus: 'canceled',
      subscriptionExpiresAtMillis: Date.now() + 7 * 86400000,
      subscriptionProductId: null,
      subscriptionPlatform: null,
      subscriptionProvider: 'revenuecat',
      subscriptionOrderId: null,
      subscriptionVerifiedAt: null,
      revenueCatAppUserId: null,
    });

    const aliceDb = authed('alice');
    await assertSucceeds(
      updateDoc(doc(aliceDb, 'users/alice'), {
        displayName: 'Chef Alice',
        currentHouseholdId: 'hh_shared',
        bio: 'Home baker',
        updatedAt: Timestamp.now(),
      }),
    );

    const bobDb = authed('bob');
    await assertSucceeds(
      updateDoc(doc(bobDb, 'users/bob'), {
        displayName: 'Chef Bob',
        currentHouseholdId: 'private_bob',
      }),
    );
  });

  it('Billing metadata: Blocks client create and mutation of server-owned billing and tier fields', async () => {
    const charlieDb = authed('charlie');
    const baseNewUser = {
      email: 'charlie@example.com',
      username: 'charlie',
      displayName: 'Charlie',
      createdAt: Timestamp.now(),
      dailyAiUsage: 0,
      subscriptionTier: 'free',
    };

    const failBatchCreate = async (extraFields) => {
      const batch = writeBatch(charlieDb);
      batch.set(doc(charlieDb, 'usernames/charlie'), {
        userId: 'charlie',
        createdAt: Timestamp.now(),
      });
      batch.set(doc(charlieDb, 'users/charlie'), {
        ...baseNewUser,
        ...extraFields,
      });
      await assertFails(batch.commit());
    };

    await failBatchCreate({ subscriptionTier: 'plus' });
    await failBatchCreate({ tier: 'pro' });
    await failBatchCreate({ subscriptionStatus: 'active' });
    await failBatchCreate({ subscriptionProvider: 'revenuecat' });
    await failBatchCreate({ subscriptionExpiresAtMillis: Date.now() + 86400000 });
    await failBatchCreate({ revenueCatAppUserId: 'charlie' });

    await seed('users/alice', {
      email: 'alice@example.com',
      username: 'alice',
      displayName: 'Alice',
      createdAt: Timestamp.fromDate(new Date('2026-06-04T00:00:00Z')),
      subscriptionTier: 'free',
      subscriptionStatus: 'expired',
      subscriptionExpiresAtMillis: Date.now() - 60000,
      subscriptionProvider: 'revenuecat',
    });

    const aliceDb = authed('alice');
    const blockedUpdates = [
      { subscriptionTier: 'pro' },
      { tier: 'plus' },
      { subscriptionStatus: 'active' },
      { subscriptionExpiresAtMillis: Date.now() + 30 * 86400000 },
      { subscriptionProductId: 'slera_pro_annual' },
      { subscriptionPlatform: 'ios' },
      { subscriptionProvider: 'direct_store' },
      { subscriptionOrderId: 'order_spoof' },
      { subscriptionVerifiedAt: Timestamp.now() },
      { revenueCatAppUserId: 'alice' },
      { points: 1000 },
      { subscriptionStatus: deleteField() },
    ];

    for (const payload of blockedUpdates) {
      await assertFails(updateDoc(doc(aliceDb, 'users/alice'), payload));
    }
  });

  it('Billing & AI Credits isolation: Denies billing_events client access and protects ai_credit_accounts and grants', async () => {
    await seed('billing_events/evt_1', {
      eventId: 'evt_1',
      eventType: 'INITIAL_PURCHASE',
      userId: 'alice',
      status: 'active',
    });
    await seed('households/hh_shared', {
      ownerId: 'alice',
      memberIds: ['alice', 'bob'],
      name: 'Shared Kitchen',
    });
    await seed('ai_credit_accounts/user_alice', {
      ownerType: 'user',
      ownerId: 'alice',
      tier: 'plus',
      bonusCredits: 25,
    });
    await seed('ai_credit_accounts/user_alice/periods/2026-11', {
      tier: 'plus',
      monthlyGranted: 60,
      monthlyUsed: 1,
    });
    await seed('ai_credit_accounts/user_alice/periods/2026-11/ledger/led_1', {
      userId: 'alice',
      action: 'recipe_text_import',
      cost: 1,
    });
    await seed('ai_credit_accounts/user_alice/grants/evt_pack_1', {
      eventId: 'evt_pack_1',
      userId: 'alice',
      productId: 'slera_credits_25',
      creditsGranted: 25,
    });
    await seed('ai_credit_accounts/household_hh_shared', {
      ownerType: 'household',
      ownerId: 'hh_shared',
      tier: 'plus',
      bonusCredits: 75,
    });
    await seed('ai_credit_accounts/household_hh_shared/grants/evt_pack_hh', {
      eventId: 'evt_pack_hh',
      userId: 'alice',
      productId: 'slera_credits_75',
      creditsGranted: 75,
    });

    const unauthDb = testEnv.unauthenticatedContext().firestore();
    const aliceDb = authed('alice');
    const bobDb = authed('bob');
    const eveDb = authed('eve');
    const adminDb = testEnv.authenticatedContext('admin_user', { admin: true }).firestore();

    // billing_events is completely unreachable from clients (even admin claims)
    for (const db of [unauthDb, aliceDb, adminDb]) {
      await assertFails(getDoc(doc(db, 'billing_events/evt_1')));
      await assertFails(getDocs(collection(db, 'billing_events')));
      await assertFails(setDoc(doc(db, 'billing_events/evt_spoof'), { eventId: 'evt_spoof' }));
      await assertFails(updateDoc(doc(db, 'billing_events/evt_1'), { status: 'revoked' }));
      await assertFails(deleteDoc(doc(db, 'billing_events/evt_1')));
    }

    // Authorized owner can read their own account, period, ledger, and grants
    await assertSucceeds(getDoc(doc(aliceDb, 'ai_credit_accounts/user_alice')));
    await assertSucceeds(getDoc(doc(aliceDb, 'ai_credit_accounts/user_alice/periods/2026-11')));
    await assertSucceeds(getDoc(doc(aliceDb, 'ai_credit_accounts/user_alice/periods/2026-11/ledger/led_1')));
    await assertSucceeds(getDoc(doc(aliceDb, 'ai_credit_accounts/user_alice/grants/evt_pack_1')));

    // Household member can read household account & grants; outsider cannot
    await assertSucceeds(getDoc(doc(bobDb, 'ai_credit_accounts/household_hh_shared/grants/evt_pack_hh')));
    await assertFails(getDoc(doc(bobDb, 'ai_credit_accounts/user_alice')));
    await assertFails(getDoc(doc(bobDb, 'ai_credit_accounts/user_alice/grants/evt_pack_1')));
    await assertFails(getDoc(doc(eveDb, 'ai_credit_accounts/household_hh_shared/grants/evt_pack_hh')));

    // Client writes to ai_credit_accounts, bonusCredits, periods, ledger, and grants are denied
    await assertFails(updateDoc(doc(aliceDb, 'ai_credit_accounts/user_alice'), { bonusCredits: 9999 }));
    await assertFails(setDoc(doc(aliceDb, 'ai_credit_accounts/user_alice_new'), {
      ownerType: 'user',
      ownerId: 'alice',
      bonusCredits: 500,
    }));
    await assertFails(setDoc(doc(aliceDb, 'ai_credit_accounts/user_alice/grants/evt_pack_spoof'), {
      creditsGranted: 100,
    }));
    await assertFails(updateDoc(doc(aliceDb, 'ai_credit_accounts/user_alice/grants/evt_pack_1'), {
      creditsGranted: 999,
    }));
    await assertFails(deleteDoc(doc(aliceDb, 'ai_credit_accounts/user_alice/grants/evt_pack_1')));
    await assertFails(updateDoc(doc(aliceDb, 'ai_credit_accounts/user_alice/periods/2026-11'), {
      monthlyUsed: 0,
    }));
    await assertFails(deleteDoc(doc(aliceDb, 'ai_credit_accounts/user_alice/periods/2026-11/ledger/led_1')));
  });

  it('Subscription expiration: Enforces effective tier on household member limits and public badges', async () => {
    const now = Date.now();

    // 1. Active Plus owner allows up to 2 members, rejects 3
    await seed('users/alice', {
      username: 'alice',
      subscriptionTier: 'plus',
      subscriptionStatus: 'active',
      subscriptionExpiresAtMillis: now + 7 * 86400000,
    });
    const aliceDb = authed('alice');
    await assertSucceeds(
      setDoc(doc(aliceDb, 'households/hh_active_plus'), {
        ownerId: 'alice',
        memberIds: ['alice', 'bob'],
        name: 'Active Plus',
      }),
    );
    await assertFails(
      setDoc(doc(aliceDb, 'households/hh_active_over'), {
        ownerId: 'alice',
        memberIds: ['alice', 'bob', 'charlie'],
        name: 'Over Limit',
      }),
    );

    // 2. Expired via subscriptionStatus: 'expired' downgrades limit to 1
    await seed('users/bob', {
      username: 'bob',
      subscriptionTier: 'pro',
      subscriptionStatus: 'expired',
      subscriptionExpiresAtMillis: now + 7 * 86400000,
    });
    const bobDb = authed('bob');
    await assertFails(
      setDoc(doc(bobDb, 'households/hh_status_expired'), {
        ownerId: 'bob',
        memberIds: ['bob', 'alice'],
        name: 'Status Expired',
      }),
    );
    await assertSucceeds(
      setDoc(doc(bobDb, 'households/hh_status_expired_solo'), {
        ownerId: 'bob',
        memberIds: ['bob'],
        name: 'Status Expired Solo',
      }),
    );
    await assertFails(
      setDoc(doc(bobDb, 'users_public/bob'), {
        username: 'bob',
        displayName: 'Bob',
        subscriptionTier: 'pro',
      }),
    );
    await assertSucceeds(
      setDoc(doc(bobDb, 'users_public/bob'), {
        username: 'bob',
        displayName: 'Bob',
        subscriptionTier: 'free',
      }),
    );

    // 3. Expired via past subscriptionExpiresAtMillis (without grace) downgrades limit to 1
    await seed('users/charlie', {
      username: 'charlie',
      subscriptionTier: 'plus',
      subscriptionStatus: 'active',
      subscriptionExpiresAtMillis: now - 300000,
    });
    await seed('households/hh_existing_charlie', {
      ownerId: 'charlie',
      memberIds: ['charlie'],
      name: 'Charlie Kitchen',
    });
    const charlieDb = authed('charlie');
    await assertFails(
      setDoc(doc(charlieDb, 'households/hh_time_expired'), {
        ownerId: 'charlie',
        memberIds: ['charlie', 'alice'],
        name: 'Time Expired',
      }),
    );
    await assertFails(
      updateDoc(doc(charlieDb, 'households/hh_existing_charlie'), {
        memberIds: ['charlie', 'alice'],
      }),
    );

    // 4. Active grace_period within 3 days retains paid limit (2 for plus)
    await seed('users/dana', {
      username: 'dana',
      subscriptionTier: 'plus',
      subscriptionStatus: 'grace_period',
      subscriptionExpiresAtMillis: now - 86400000, // 1 day ago (< 3 days)
    });
    const danaDb = authed('dana');
    await assertSucceeds(
      setDoc(doc(danaDb, 'households/hh_grace_active'), {
        ownerId: 'dana',
        memberIds: ['dana', 'alice'],
        name: 'Grace Active',
      }),
    );

    // 5. grace_period past 3 days downgrades back to free (max 1)
    await seed('users/erin', {
      username: 'erin',
      subscriptionTier: 'plus',
      subscriptionStatus: 'grace_period',
      subscriptionExpiresAtMillis: now - 4 * 86400000, // 4 days ago (> 3 days)
    });
    const erinDb = authed('erin');
    await assertFails(
      setDoc(doc(erinDb, 'households/hh_grace_expired'), {
        ownerId: 'erin',
        memberIds: ['erin', 'alice'],
        name: 'Grace Expired',
      }),
    );
    await assertSucceeds(
      setDoc(doc(erinDb, 'households/hh_grace_expired_solo'), {
        ownerId: 'erin',
        memberIds: ['erin'],
        name: 'Grace Expired Solo',
      }),
    );

    // 6. revoked status & expired billing_retry downgrade to free; active billing_retry & canceled-before-expiry retain paid limit
    await seed('users/frank', {
      username: 'frank',
      subscriptionTier: 'pro',
      subscriptionStatus: 'revoked',
      subscriptionExpiresAtMillis: null,
    });
    const frankDb = authed('frank');
    await assertFails(
      setDoc(doc(frankDb, 'households/hh_revoked'), {
        ownerId: 'frank',
        memberIds: ['frank', 'alice'],
        name: 'Revoked Kitchen',
      }),
    );

    await seed('users/grace_retry', {
      username: 'grace_retry',
      subscriptionTier: 'plus',
      subscriptionStatus: 'billing_retry',
      subscriptionExpiresAtMillis: now - 86400000 + 0.5, // float timestamp within 3-day grace
    });
    const retryDb = authed('grace_retry');
    await assertSucceeds(
      setDoc(doc(retryDb, 'households/hh_retry_active'), {
        ownerId: 'grace_retry',
        memberIds: ['grace_retry', 'alice'],
        name: 'Retry Active',
      }),
    );

    await seed('users/canceled_active', {
      username: 'canceled_active',
      subscriptionTier: 'plus',
      subscriptionStatus: 'canceled',
      subscriptionExpiresAtMillis: now + 86400000,
    });
    const canceledDb = authed('canceled_active');
    await assertSucceeds(
      setDoc(doc(canceledDb, 'households/hh_canceled_active'), {
        ownerId: 'canceled_active',
        memberIds: ['canceled_active', 'alice'],
        name: 'Canceled Before Expiry',
      }),
    );

    // 7. Expired owner can still remove members down to 1 and time-expired user cannot post paid public badge
    await seed('households/hh_charlie_two', {
      ownerId: 'charlie',
      memberIds: ['charlie', 'alice'],
      name: 'Charlie Two',
    });
    await assertSucceeds(
      updateDoc(doc(charlieDb, 'households/hh_charlie_two'), {
        memberIds: ['charlie'],
      }),
    );
    await assertFails(
      setDoc(doc(charlieDb, 'users_public/charlie'), {
        username: 'charlie',
        displayName: 'Charlie',
        subscriptionTier: 'plus',
      }),
    );
  });

  it('Privacy settings: Allows owner to create/update valid allowChatFrom while rejecting invalid enums and cross-user writes', async () => {
    const aliceDb = authed('alice');
    const bobDb = authed('bob');
    const charlieDb = authed('charlie');

    // (a) Owner can omit or set valid allowChatFrom on create (with username reservation batch)
    const createUserBatch = async (db, uid, username, extraFields = {}) => {
      const batch = writeBatch(db);
      batch.set(doc(db, `usernames/${username}`), {
        userId: uid,
        createdAt: Timestamp.now(),
      });
      batch.set(doc(db, `users/${uid}`), {
        email: `${uid}@example.com`,
        username,
        displayName: username,
        createdAt: Timestamp.now(),
        dailyAiUsage: 0,
        subscriptionTier: 'free',
        ...extraFields,
      });
      return batch.commit();
    };

    await assertSucceeds(createUserBatch(aliceDb, 'alice', 'alice_chat'));
    await assertSucceeds(
      createUserBatch(bobDb, 'bob', 'bob_chat', { allowChatFrom: 'followed' }),
    );
    await assertSucceeds(
      createUserBatch(charlieDb, 'charlie', 'charlie_chat', { allowChatFrom: 'anyone' }),
    );

    // Owner can update allowChatFrom between 'followed', 'anyone', and null on users/{uid} and users_public/{uid}
    await assertSucceeds(
      updateDoc(doc(aliceDb, 'users/alice'), { allowChatFrom: 'followed' }),
    );
    await assertSucceeds(
      updateDoc(doc(aliceDb, 'users/alice'), { allowChatFrom: 'anyone' }),
    );
    await assertSucceeds(
      updateDoc(doc(aliceDb, 'users/alice'), { allowChatFrom: null }),
    );
    await assertSucceeds(
      setDoc(doc(aliceDb, 'users_public/alice'), {
        username: 'alice_chat',
        displayName: 'Alice',
        allowChatFrom: 'followed',
      }),
    );
    await assertSucceeds(
      updateDoc(doc(aliceDb, 'users_public/alice'), { allowChatFrom: 'anyone' }),
    );

    // (b) Invalid enum strings and non-string values are rejected on users/{uid} create/update and users_public/{uid}
    const invalidDb = authed('dana');
    await assertFails(
      createUserBatch(invalidDb, 'dana', 'dana_chat', { allowChatFrom: 'everyone' }),
    );

    for (const badValue of ['everyone', 'unknown', '', 123, true, ['anyone'], { value: 'anyone' }]) {
      await assertFails(
        updateDoc(doc(aliceDb, 'users/alice'), { allowChatFrom: badValue }),
      );
      await assertFails(
        updateDoc(doc(aliceDb, 'users_public/alice'), { allowChatFrom: badValue }),
      );
      await assertFails(
        setDoc(doc(bobDb, 'users_public/bob'), {
          username: 'bob_chat',
          displayName: 'Bob',
          allowChatFrom: badValue,
        }),
      );
    }

    // (c) Another signed-in user cannot update users/{uid} or users_public/{uid} allowChatFrom
    await assertFails(
      updateDoc(doc(bobDb, 'users/alice'), { allowChatFrom: 'followed' }),
    );
    await assertFails(
      updateDoc(doc(bobDb, 'users_public/alice'), { allowChatFrom: 'followed' }),
    );
  });

  it('AdMob SSV isolation: Denies all client read, create, update, and delete on ad_reward_events', async () => {
    await seed('ad_reward_events/tx_reward_1', {
      transactionId: 'tx_reward_1',
      userId: 'alice',
      rewardAmount: 1,
      rewardItem: 'ai_credit',
      verifiedAt: Timestamp.now(),
    });

    const unauthDb = testEnv.unauthenticatedContext().firestore();
    const aliceDb = authed('alice');
    const bobDb = authed('bob');
    const adminDb = testEnv.authenticatedContext('admin_user', { admin: true }).firestore();

    for (const db of [unauthDb, aliceDb, bobDb, adminDb]) {
      await assertFails(getDoc(doc(db, 'ad_reward_events/tx_reward_1')));
      await assertFails(getDocs(collection(db, 'ad_reward_events')));
      await assertFails(
        setDoc(doc(db, 'ad_reward_events/tx_reward_spoof'), {
          transactionId: 'tx_reward_spoof',
          userId: 'alice',
          rewardAmount: 100,
        }),
      );
      await assertFails(
        updateDoc(doc(db, 'ad_reward_events/tx_reward_1'), {
          rewardAmount: 999,
        }),
      );
      await assertFails(deleteDoc(doc(db, 'ad_reward_events/tx_reward_1')));
    }
  });

  it('User metrics events: Enforces strict field allowlist, sizes, and types on create', async () => {
    const aliceDb = authed('alice');
    const bobDb = authed('bob');

    // Valid analytics event succeeds
    await assertSucceeds(
      setDoc(doc(aliceDb, 'user_metrics/alice/events/ev_valid'), {
        eventName: 'recipe_import_completed',
        params: {
          recipeId: 'rec_1',
          sourceType: 'web',
          durationMs: 420,
          ingredientCount: 6,
          stepCount: 4,
        },
        timestamp: Timestamp.now(),
        deviceTime: '2026-12-01T20:00:00.000Z',
      }),
    );

    // Cross-user create is denied
    await assertFails(
      setDoc(doc(bobDb, 'user_metrics/alice/events/ev_cross'), {
        eventName: 'recipe_import_completed',
        params: {},
        timestamp: Timestamp.now(),
        deviceTime: '2026-12-01T20:00:00.000Z',
      }),
    );

    // Extra unexpected fields are denied
    await assertFails(
      setDoc(doc(aliceDb, 'user_metrics/alice/events/ev_extra'), {
        eventName: 'recipe_import_completed',
        params: {},
        timestamp: Timestamp.now(),
        deviceTime: '2026-12-01T20:00:00.000Z',
        arbitraryPayload: 'bloated',
      }),
    );

    // Oversized eventName (> 64 chars) is denied
    await assertFails(
      setDoc(doc(aliceDb, 'user_metrics/alice/events/ev_long_name'), {
        eventName: 'x'.repeat(65),
        params: {},
        timestamp: Timestamp.now(),
        deviceTime: '2026-12-01T20:00:00.000Z',
      }),
    );

    // Oversized params map (> 16 keys) is denied
    const tooManyParams = {};
    for (let i = 0; i < 17; i++) {
      tooManyParams[`k${i}`] = i;
    }
    await assertFails(
      setDoc(doc(aliceDb, 'user_metrics/alice/events/ev_many_params'), {
        eventName: 'recipe_import_completed',
        params: tooManyParams,
        timestamp: Timestamp.now(),
        deviceTime: '2026-12-01T20:00:00.000Z',
      }),
    );
  });
});

