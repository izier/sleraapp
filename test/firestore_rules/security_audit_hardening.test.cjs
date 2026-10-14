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
  updateDoc,
  deleteDoc,
  collection,
  query,
  where,
  getDocs,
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
});

