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
  Timestamp,
} = require('firebase/firestore');

const projectId = 'slera-posts-rules-test';

describe('Posts, Comments Attachments, Saved Posts & Reposts Firestore Rules', function () {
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

  function validPostPayload(overrides = {}) {
    return {
      userId: 'user_a',
      recipeId: 'rec_1',
      recipeTitle: 'Nasi Goreng Kampung',
      caption: 'Delicious and quick!',
      tweakNote: 'Extra chili',
      rating: 5,
      photoUrl: null,
      visibility: 'public',
      likeCount: 0,
      createdAt: Timestamp.now(),
      authorName: 'Maya',
      authorAvatarUrl: null,
      ...overrides,
    };
  }

  function validStandalonePostPayload(overrides = {}) {
    return {
      userId: 'user_a',
      caption: 'Weekend prep session went great!',
      visibility: 'public',
      likeCount: 0,
      createdAt: Timestamp.now(),
      authorName: 'Maya',
      ...overrides,
    };
  }

  it('allows standalone text post, photo post, and post with optional recipe & rating, while rejecting empty posts', async () => {
    // Standalone text post (no recipeId, no rating, no photos)
    await assertSucceeds(
      setDoc(doc(authed('user_a'), 'posts/text_only'), validStandalonePostPayload()),
    );

    // Photo-only post (empty caption, non-empty photoUrls)
    await assertSucceeds(
      setDoc(
        doc(authed('user_a'), 'posts/photo_only'),
        validStandalonePostPayload({
          caption: '',
          photoUrls: ['https://cdn.example.com/plated.jpg'],
        }),
      ),
    );

    // Recipe-attached post with optional rating and nullable fields set to null
    await assertSucceeds(
      setDoc(
        doc(authed('user_a'), 'posts/recipe_attached'),
        validPostPayload({
          caption: '',
          photoUrls: [],
          tweakNote: null,
          rating: 4,
          authorAvatarUrl: 'https://cdn.example.com/avatar.jpg',
        }),
      ),
    );

    // Reject empty post (no caption, no photoUrls, no recipeId)
    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/empty_1'),
        validStandalonePostPayload({caption: ''}),
      ),
    );
    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/empty_2'),
        validPostPayload({
          caption: '',
          recipeId: null,
          recipeTitle: null,
          rating: null,
          photoUrls: [],
        }),
      ),
    );

    // Reject clearing meaningful content on update
    await assertFails(
      updateDoc(doc(authed('user_a'), 'posts/text_only'), {caption: ''}),
    );

    // Reject invalid optional recipe/rating/tweakNote values
    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/bad_recipe_id'),
        validStandalonePostPayload({recipeId: ''}),
      ),
    );
    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/bad_rating_high'),
        validPostPayload({rating: 6}),
      ),
    );
    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/bad_rating_low'),
        validPostPayload({rating: 0}),
      ),
    );
    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/bad_tweak'),
        validPostPayload({tweakNote: 'x'.repeat(501)}),
      ),
    );
  });

  it('allows owner to create valid post with likeCount == 0 and blocks spoofed author or initial likes', async () => {
    await assertSucceeds(
      setDoc(doc(authed('user_a'), 'posts/p1'), validPostPayload()),
    );

    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/p2'),
        validPostPayload({userId: 'user_b'}),
      ),
    );

    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/p3'),
        validPostPayload({likeCount: 10}),
      ),
    );

    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/p4'),
        validPostPayload({photoUrl: 'http://insecure.example.com/a.jpg'}),
      ),
    );
  });

  it('enforces public vs private reads and owner-only updates/deletes', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'posts/pub_1'), validPostPayload({visibility: 'public'}));
      await setDoc(doc(db, 'posts/priv_1'), validPostPayload({visibility: 'private'}));
    });

    await assertSucceeds(getDoc(doc(authed('user_b'), 'posts/pub_1')));
    await assertFails(getDoc(doc(authed('user_b'), 'posts/priv_1')));
    await assertSucceeds(getDoc(doc(authed('user_a'), 'posts/priv_1')));

    await assertSucceeds(
      updateDoc(doc(authed('user_a'), 'posts/pub_1'), {
        caption: 'Even better next day',
        rating: 4,
        recipeId: 'rec_2',
        recipeTitle: 'Nasi Goreng Spesial',
        updatedAt: Timestamp.now(),
      }),
    );

    // Non-owner cannot update or delete; owner cannot tamper counters or immutable fields.
    await assertFails(
      updateDoc(doc(authed('user_b'), 'posts/pub_1'), {caption: 'hijack'}),
    );
    await assertFails(
      updateDoc(doc(authed('user_a'), 'posts/pub_1'), {likeCount: 5}),
    );
    await assertFails(
      updateDoc(doc(authed('user_a'), 'posts/pub_1'), {commentsCount: 5}),
    );
    await assertFails(
      updateDoc(doc(authed('user_a'), 'posts/pub_1'), {repostsCount: 5}),
    );
    await assertFails(
      updateDoc(doc(authed('user_a'), 'posts/pub_1'), {authorName: 'Impostor'}),
    );
    await assertFails(deleteDoc(doc(authed('user_b'), 'posts/pub_1')));
    await assertSucceeds(deleteDoc(doc(authed('user_a'), 'posts/pub_1')));
  });

  it('validates photoUrls list bounds and https URLs on create and update', async () => {
    const validUrls4 = [
      'https://cdn.example.com/1.jpg',
      'https://cdn.example.com/2.jpg',
      'https://cdn.example.com/3.jpg',
      'https://cdn.example.com/4.jpg',
    ];

    await assertSucceeds(
      setDoc(
        doc(authed('user_a'), 'posts/urls_empty'),
        validPostPayload({photoUrls: []}),
      ),
    );

    await assertSucceeds(
      setDoc(
        doc(authed('user_a'), 'posts/urls_4'),
        validPostPayload({photoUrls: validUrls4}),
      ),
    );

    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/urls_5'),
        validPostPayload({
          photoUrls: [...validUrls4, 'https://cdn.example.com/5.jpg'],
        }),
      ),
    );

    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/urls_http'),
        validPostPayload({
          photoUrls: ['https://cdn.example.com/1.jpg', 'http://insecure.example.com/2.jpg'],
        }),
      ),
    );

    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/urls_empty_str'),
        validPostPayload({photoUrls: ['']}),
      ),
    );

    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/urls_too_long'),
        validPostPayload({photoUrls: [`https://cdn.example.com/${'a'.repeat(990)}`]}),
      ),
    );

    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/urls_not_list'),
        validPostPayload({photoUrls: 'https://cdn.example.com/1.jpg'}),
      ),
    );

    // Owner can update photoUrls to a valid list, but invalid updates fail.
    await assertSucceeds(
      updateDoc(doc(authed('user_a'), 'posts/urls_empty'), {
        photoUrls: ['https://cdn.example.com/updated.jpg'],
      }),
    );
    await assertFails(
      updateDoc(doc(authed('user_a'), 'posts/urls_empty'), {
        photoUrls: [...validUrls4, 'https://cdn.example.com/5.jpg'],
      }),
    );
    await assertFails(
      updateDoc(doc(authed('user_a'), 'posts/urls_empty'), {
        photoUrls: ['http://bad.example.com/1.jpg'],
      }),
    );
  });

  it('enforces commentsCount == 0 and repostsCount == 0 on create and immutability on update', async () => {
    await assertSucceeds(
      setDoc(
        doc(authed('user_a'), 'posts/cc_zero'),
        validPostPayload({commentsCount: 0, repostsCount: 0}),
      ),
    );

    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/cc_nonzero'),
        validPostPayload({commentsCount: 2}),
      ),
    );

    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/rc_nonzero'),
        validPostPayload({repostsCount: 1}),
      ),
    );

    await assertFails(
      setDoc(
        doc(authed('user_a'), 'posts/cc_float'),
        validPostPayload({commentsCount: 0.5}),
      ),
    );

    // Seed post with server-updated commentsCount & repostsCount and verify owner
    // can update caption without touching counts, while modifying counts is rejected.
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(
        doc(ctx.firestore(), 'posts/cc_seeded'),
        validPostPayload({commentsCount: 3, repostsCount: 2}),
      );
    });

    await assertSucceeds(
      updateDoc(doc(authed('user_a'), 'posts/cc_seeded'), {
        caption: 'Updated caption',
      }),
    );

    await assertFails(
      updateDoc(doc(authed('user_a'), 'posts/cc_seeded'), {
        commentsCount: 4,
      }),
    );
    await assertFails(
      updateDoc(doc(authed('user_a'), 'posts/cc_seeded'), {
        repostsCount: 3,
      }),
    );
    await assertFails(
      updateDoc(doc(authed('user_a'), 'posts/cc_zero'), {
        commentsCount: 1,
      }),
    );
  });

  it('allows public post likes, comments, comment likes, replies, and reply likes for signed-in users', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(
        doc(ctx.firestore(), 'posts/pub_social'),
        validPostPayload({visibility: 'public', commentsCount: 0}),
      );
    });

    // Post likes
    await assertSucceeds(
      setDoc(doc(authed('user_b'), 'posts/pub_social/likes/user_b'), {
        userId: 'user_b',
        createdAt: Timestamp.now(),
      }),
    );
    await assertSucceeds(
      getDoc(doc(authed('user_c'), 'posts/pub_social/likes/user_b')),
    );
    await assertFails(
      setDoc(doc(authed('user_b'), 'posts/pub_social/likes/user_c'), {
        userId: 'user_c',
        createdAt: Timestamp.now(),
      }),
    );
    await assertFails(
      setDoc(doc(authed('user_c'), 'posts/pub_social/likes/user_c'), {
        userId: 'user_c',
        createdAt: Timestamp.now(),
        extra: true,
      }),
    );
    await assertFails(
      deleteDoc(doc(authed('user_c'), 'posts/pub_social/likes/user_b')),
    );
    await assertSucceeds(
      deleteDoc(doc(authed('user_b'), 'posts/pub_social/likes/user_b')),
    );

    // Post comments
    await assertSucceeds(
      setDoc(doc(authed('user_b'), 'posts/pub_social/comments/c1'), {
        userId: 'user_b',
        username: 'userb',
        displayName: 'User B',
        text: 'Looks super crispy!',
        createdAt: Timestamp.now(),
        likesCount: 0,
        replyCount: 0,
        type: 'comment',
      }),
    );
    await assertSucceeds(
      getDoc(doc(authed('user_c'), 'posts/pub_social/comments/c1')),
    );
    await assertSucceeds(
      updateDoc(doc(authed('user_b'), 'posts/pub_social/comments/c1'), {
        text: 'Looks super crispy and savory!',
        updatedAt: Timestamp.now(),
      }),
    );
    await assertFails(
      updateDoc(doc(authed('user_c'), 'posts/pub_social/comments/c1'), {
        text: 'hijacked comment',
      }),
    );
    await assertFails(
      updateDoc(doc(authed('user_b'), 'posts/pub_social/comments/c1'), {
        likesCount: 99,
      }),
    );

    // Comment likes
    await assertSucceeds(
      setDoc(doc(authed('user_c'), 'posts/pub_social/comments/c1/likes/user_c'), {
        userId: 'user_c',
        createdAt: Timestamp.now(),
      }),
    );
    await assertSucceeds(
      getDoc(doc(authed('user_b'), 'posts/pub_social/comments/c1/likes/user_c')),
    );
    await assertSucceeds(
      deleteDoc(doc(authed('user_c'), 'posts/pub_social/comments/c1/likes/user_c')),
    );

    // Replies and reply likes
    await assertSucceeds(
      setDoc(doc(authed('user_c'), 'posts/pub_social/comments/c1/replies/r1'), {
        userId: 'user_c',
        username: 'userc',
        displayName: 'User C',
        text: 'Agreed, great char!',
        parentId: 'c1',
        createdAt: Timestamp.now(),
        likesCount: 0,
        replyCount: 0,
        type: 'reply',
      }),
    );
    await assertSucceeds(
      getDoc(doc(authed('user_b'), 'posts/pub_social/comments/c1/replies/r1')),
    );
    await assertSucceeds(
      updateDoc(doc(authed('user_c'), 'posts/pub_social/comments/c1/replies/r1'), {
        text: 'Agreed, great char and color!',
      }),
    );
    await assertFails(
      updateDoc(doc(authed('user_b'), 'posts/pub_social/comments/c1/replies/r1'), {
        text: 'hijack reply',
      }),
    );
    await assertSucceeds(
      setDoc(
        doc(authed('user_b'), 'posts/pub_social/comments/c1/replies/r1/likes/user_b'),
        {userId: 'user_b', createdAt: Timestamp.now()},
      ),
    );
    await assertSucceeds(
      deleteDoc(
        doc(authed('user_b'), 'posts/pub_social/comments/c1/replies/r1/likes/user_b'),
      ),
    );
    await assertSucceeds(
      deleteDoc(doc(authed('user_c'), 'posts/pub_social/comments/c1/replies/r1')),
    );
    await assertSucceeds(
      deleteDoc(doc(authed('user_b'), 'posts/pub_social/comments/c1')),
    );
  });

  it('supports comment and reply recipe/photo attachments across posts and recipes while guarding empty/invalid payloads', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(doc(db, 'posts/pub_attach'), validPostPayload({visibility: 'public'}));
      await setDoc(doc(db, 'recipes/rec_attach'), {
        id: 'rec_attach',
        title: 'Soto Ayam',
        authorId: 'user_a',
        visibility: 'public',
        sourceType: 'manual',
        servings: 2,
        ingredients: ['Chicken'],
        steps: ['Boil'],
        createdAt: Timestamp.now(),
      });
    });

    // Comment on post with attached recipe only (empty text)
    await assertSucceeds(
      setDoc(doc(authed('user_b'), 'posts/pub_attach/comments/c_recipe'), {
        userId: 'user_b',
        text: '',
        attachedRecipeId: 'rec_attach',
        attachedRecipeTitle: 'Soto Ayam',
        attachedRecipeImageUrl: 'https://cdn.example.com/soto.jpg',
        createdAt: Timestamp.now(),
        likesCount: 0,
        replyCount: 0,
      }),
    );

    // Comment on post with photo only (empty text)
    await assertSucceeds(
      setDoc(doc(authed('user_b'), 'posts/pub_attach/comments/c_photo'), {
        userId: 'user_b',
        text: '',
        photoUrl: 'https://cdn.example.com/comment_photo.jpg',
        createdAt: Timestamp.now(),
        likesCount: 0,
        replyCount: 0,
      }),
    );

    // Reply on recipe comment with attached recipe
    await assertSucceeds(
      setDoc(
        doc(authed('user_b'), 'recipes/rec_attach/comments/c_rec_1'),
        {
          userId: 'user_b',
          text: 'Try this variation!',
          attachedRecipeId: 'rec_2',
          attachedRecipeTitle: 'Soto Lamongan',
          attachedRecipeImageUrl: null,
          photoUrl: null,
          createdAt: Timestamp.now(),
          likesCount: 0,
          replyCount: 0,
        },
      ),
    );
    await assertSucceeds(
      setDoc(
        doc(authed('user_c'), 'recipes/rec_attach/comments/c_rec_1/replies/r_photo'),
        {
          userId: 'user_c',
          parentId: 'c_rec_1',
          text: '',
          photoUrl: 'https://cdn.example.com/reply_photo.jpg',
          createdAt: Timestamp.now(),
          likesCount: 0,
          replyCount: 0,
        },
      ),
    );

    // Reject empty comment with no attachment
    await assertFails(
      setDoc(doc(authed('user_b'), 'posts/pub_attach/comments/c_empty'), {
        userId: 'user_b',
        text: '',
        createdAt: Timestamp.now(),
      }),
    );
    await assertFails(
      setDoc(doc(authed('user_b'), 'posts/pub_attach/comments/c_empty_id'), {
        userId: 'user_b',
        text: '',
        attachedRecipeId: '',
        createdAt: Timestamp.now(),
      }),
    );

    // Reject non-https attachment URLs and oversized comment text (> 1000)
    await assertFails(
      setDoc(doc(authed('user_b'), 'posts/pub_attach/comments/c_bad_photo'), {
        userId: 'user_b',
        text: '',
        photoUrl: 'http://insecure.example.com/pic.jpg',
        createdAt: Timestamp.now(),
      }),
    );
    await assertFails(
      setDoc(doc(authed('user_b'), 'posts/pub_attach/comments/c_bad_rec_img'), {
        userId: 'user_b',
        text: 'Nice',
        attachedRecipeId: 'rec_1',
        attachedRecipeImageUrl: 'http://insecure.example.com/rec.jpg',
        createdAt: Timestamp.now(),
      }),
    );
    await assertFails(
      setDoc(doc(authed('user_b'), 'posts/pub_attach/comments/c_long_text'), {
        userId: 'user_b',
        text: 'a'.repeat(1001),
        createdAt: Timestamp.now(),
      }),
    );

    // Reject non-zero counters on comment with attachment
    await assertFails(
      setDoc(doc(authed('user_b'), 'posts/pub_attach/comments/c_bad_count'), {
        userId: 'user_b',
        text: '',
        photoUrl: 'https://cdn.example.com/pic.jpg',
        likesCount: 3,
      }),
    );
  });

  it('blocks non-owner likes, comments, and replies on private or missing posts', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      const db = ctx.firestore();
      await setDoc(
        doc(db, 'posts/priv_social'),
        validPostPayload({visibility: 'private'}),
      );
      await setDoc(doc(db, 'posts/priv_social/likes/user_a'), {
        userId: 'user_a',
        createdAt: Timestamp.now(),
      });
      await setDoc(doc(db, 'posts/priv_social/comments/c_priv'), {
        userId: 'user_a',
        text: 'Private note',
        createdAt: Timestamp.now(),
        likesCount: 0,
        replyCount: 0,
      });
      await setDoc(doc(db, 'posts/priv_social/comments/c_priv/likes/user_a'), {
        userId: 'user_a',
        createdAt: Timestamp.now(),
      });
      await setDoc(doc(db, 'posts/priv_social/comments/c_priv/replies/r_priv'), {
        userId: 'user_a',
        parentId: 'c_priv',
        text: 'Private reply',
        createdAt: Timestamp.now(),
        likesCount: 0,
        replyCount: 0,
      });
      await setDoc(
        doc(db, 'posts/priv_social/comments/c_priv/replies/r_priv/likes/user_a'),
        {userId: 'user_a', createdAt: Timestamp.now()},
      );
    });

    // Non-owner blocked from reading or writing any subcollection on private post
    await assertFails(
      getDoc(doc(authed('user_b'), 'posts/priv_social/likes/user_a')),
    );
    await assertFails(
      setDoc(doc(authed('user_b'), 'posts/priv_social/likes/user_b'), {
        userId: 'user_b',
        createdAt: Timestamp.now(),
      }),
    );
    await assertFails(
      getDoc(doc(authed('user_b'), 'posts/priv_social/comments/c_priv')),
    );
    await assertFails(
      setDoc(doc(authed('user_b'), 'posts/priv_social/comments/c_b'), {
        userId: 'user_b',
        text: 'Sneaky comment',
        createdAt: Timestamp.now(),
      }),
    );
    await assertFails(
      getDoc(doc(authed('user_b'), 'posts/priv_social/comments/c_priv/likes/user_a')),
    );
    await assertFails(
      setDoc(doc(authed('user_b'), 'posts/priv_social/comments/c_priv/likes/user_b'), {
        userId: 'user_b',
        createdAt: Timestamp.now(),
      }),
    );
    await assertFails(
      getDoc(doc(authed('user_b'), 'posts/priv_social/comments/c_priv/replies/r_priv')),
    );
    await assertFails(
      setDoc(doc(authed('user_b'), 'posts/priv_social/comments/c_priv/replies/r_b'), {
        userId: 'user_b',
        parentId: 'c_priv',
        text: 'Sneaky reply',
        createdAt: Timestamp.now(),
      }),
    );
    await assertFails(
      getDoc(
        doc(authed('user_b'), 'posts/priv_social/comments/c_priv/replies/r_priv/likes/user_a'),
      ),
    );
    await assertFails(
      setDoc(
        doc(authed('user_b'), 'posts/priv_social/comments/c_priv/replies/r_priv/likes/user_b'),
        {userId: 'user_b', createdAt: Timestamp.now()},
      ),
    );

    // Unauthenticated & non-existent post subcollection writes also blocked
    const unauthDb = testEnv.unauthenticatedContext().firestore();
    await assertFails(
      getDoc(doc(unauthDb, 'posts/priv_social/comments/c_priv')),
    );
    await assertFails(
      setDoc(doc(authed('user_b'), 'posts/does_not_exist/likes/user_b'), {
        userId: 'user_b',
        createdAt: Timestamp.now(),
      }),
    );

    // Owner can still read and interact with their own private post
    await assertSucceeds(
      getDoc(doc(authed('user_a'), 'posts/priv_social/comments/c_priv')),
    );
    await assertSucceeds(
      deleteDoc(doc(authed('user_a'), 'posts/priv_social/likes/user_a')),
    );
    await assertSucceeds(
      setDoc(doc(authed('user_a'), 'posts/priv_social/likes/user_a'), {
        userId: 'user_a',
        createdAt: Timestamp.now(),
      }),
    );
    await assertSucceeds(
      setDoc(doc(authed('user_a'), 'posts/priv_social/comments/c_owner_2'), {
        userId: 'user_a',
        text: 'Owner follow-up note',
        createdAt: Timestamp.now(),
      }),
    );
  });

  it('enforces owner-only CRUD and schema validation for users/{userId}/saved_posts/{postId}', async () => {
    const ownerDb = authed('user_a');
    const otherDb = authed('user_b');

    await assertSucceeds(
      setDoc(doc(ownerDb, 'users/user_a/saved_posts/post_1'), {
        postId: 'post_1',
        savedAt: Timestamp.now(),
      }),
    );
    await assertSucceeds(
      getDoc(doc(ownerDb, 'users/user_a/saved_posts/post_1')),
    );

    // Non-owner cannot read, write, or delete
    await assertFails(
      getDoc(doc(otherDb, 'users/user_a/saved_posts/post_1')),
    );
    await assertFails(
      setDoc(doc(otherDb, 'users/user_a/saved_posts/post_2'), {
        postId: 'post_2',
        savedAt: Timestamp.now(),
      }),
    );
    await assertFails(
      deleteDoc(doc(otherDb, 'users/user_a/saved_posts/post_1')),
    );

    // Invalid payloads rejected
    await assertFails(
      setDoc(doc(ownerDb, 'users/user_a/saved_posts/post_mismatch'), {
        postId: 'other_id',
        savedAt: Timestamp.now(),
      }),
    );
    await assertFails(
      setDoc(doc(ownerDb, 'users/user_a/saved_posts/post_no_ts'), {
        postId: 'post_no_ts',
      }),
    );
    await assertFails(
      setDoc(doc(ownerDb, 'users/user_a/saved_posts/post_extra'), {
        postId: 'post_extra',
        savedAt: Timestamp.now(),
        extra: 'nope',
      }),
    );

    await assertSucceeds(
      deleteDoc(doc(ownerDb, 'users/user_a/saved_posts/post_1')),
    );
  });

  it('allows reposts with targetType post, recipe, or bite and rejects invalid targetTypes or spoofing', async () => {
    const ownerDb = authed('user_a');
    const otherDb = authed('user_b');

    await assertSucceeds(
      setDoc(doc(ownerDb, 'users/user_a/reposts/post_1'), {
        id: 'post_1',
        userId: 'user_a',
        userDisplayName: 'Maya',
        targetId: 'post_1',
        targetType: 'post',
        targetTitle: 'Weekend prep session went great!',
        repostedAt: Timestamp.now(),
      }),
    );

    await assertSucceeds(
      setDoc(doc(ownerDb, 'users/user_a/reposts/rec_1'), {
        id: 'rec_1',
        userId: 'user_a',
        userDisplayName: 'Maya',
        targetId: 'rec_1',
        targetType: 'recipe',
        targetTitle: 'Nasi Goreng Kampung',
        repostedAt: Timestamp.now(),
      }),
    );

    await assertSucceeds(
      setDoc(doc(ownerDb, 'users/user_a/reposts/bite_1'), {
        id: 'bite_1',
        userId: 'user_a',
        userDisplayName: 'Maya',
        targetId: 'bite_1',
        targetType: 'bite',
        targetTitle: 'Quick Chopping Trick',
        repostedAt: Timestamp.now(),
      }),
    );

    // Publicly readable
    await assertSucceeds(
      getDoc(doc(otherDb, 'users/user_a/reposts/post_1')),
    );

    // Reject invalid targetType (e.g. 'plate'), mismatched IDs, or non-owner writes
    await assertFails(
      setDoc(doc(ownerDb, 'users/user_a/reposts/bad_type'), {
        userId: 'user_a',
        targetId: 'bad_type',
        targetType: 'plate',
        repostedAt: Timestamp.now(),
      }),
    );
    await assertFails(
      setDoc(doc(ownerDb, 'users/user_a/reposts/bad_target'), {
        userId: 'user_a',
        targetId: 'different_id',
        targetType: 'post',
        repostedAt: Timestamp.now(),
      }),
    );
    await assertFails(
      setDoc(doc(otherDb, 'users/user_a/reposts/post_hijack'), {
        userId: 'user_a',
        targetId: 'post_hijack',
        targetType: 'post',
        repostedAt: Timestamp.now(),
      }),
    );
    await assertFails(
      deleteDoc(doc(otherDb, 'users/user_a/reposts/post_1')),
    );
    await assertSucceeds(
      deleteDoc(doc(ownerDb, 'users/user_a/reposts/post_1')),
    );
  });
});
