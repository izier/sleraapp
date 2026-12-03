const fs = require('node:fs');
const path = require('node:path');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {doc, setDoc} = require('firebase/firestore');
const {
  ref,
  uploadString,
  getBytes,
  deleteObject,
} = require('firebase/storage');

const projectId = 'sleraapp';

describe('Firebase Storage Security Rules Tests', function () {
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
      storage: {
        rules: fs.readFileSync(
          path.join(__dirname, '..', '..', 'storage.rules'),
          'utf8',
        ),
      },
    });
  });

  beforeEach(async () => {
    await testEnv.clearFirestore();
    await testEnv.clearStorage();
  });

  after(async () => {
    await testEnv.cleanup();
  });

  function authedStorage(uid) {
    return testEnv.authenticatedContext(uid).storage();
  }

  function unauthedStorage() {
    return testEnv.unauthenticatedContext().storage();
  }

  async function seedFile(storagePath, content = 'seed-bytes', contentType = 'text/plain') {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await uploadString(ref(context.storage(), storagePath), content, 'raw', {
        contentType,
      });
    });
  }

  async function seedChatRoom(roomId, participantIds) {
    await testEnv.withSecurityRulesDisabled(async (context) => {
      await setDoc(doc(context.firestore(), 'chat_rooms', roomId), {
        participantIds,
      });
    });
  }

  it('blocks unauthenticated reads on private user, recipe, bite, and chat paths while keeping public recipes and avatars readable', async () => {
    await seedChatRoom('room_1', ['alice', 'charlie']);
    await seedFile('users/alice/temp_recipe_parse/clip.mp4', 'vid', 'video/mp4');
    await seedFile('recipes/alice/private/secret.jpg', 'img', 'image/jpeg');
    await seedFile('recipes/alice/legacy.jpg', 'img', 'image/jpeg');
    await seedFile('recipes/alice/public/dish.jpg', 'img', 'image/jpeg');
    await seedFile('bites/alice/clip.mp4', 'vid', 'video/mp4');
    await seedFile('chat_rooms/room_1/alice/photo.jpg', 'img', 'image/jpeg');
    await seedFile('avatars/alice/avatar.jpg', 'img', 'image/jpeg');

    const guest = unauthedStorage();
    await assertFails(getBytes(ref(guest, 'users/alice/temp_recipe_parse/clip.mp4')));
    await assertFails(getBytes(ref(guest, 'recipes/alice/private/secret.jpg')));
    await assertFails(getBytes(ref(guest, 'recipes/alice/legacy.jpg')));
    await assertFails(getBytes(ref(guest, 'bites/alice/clip.mp4')));
    await assertFails(getBytes(ref(guest, 'chat_rooms/room_1/alice/photo.jpg')));

    await assertSucceeds(getBytes(ref(guest, 'recipes/alice/public/dish.jpg')));
    await assertSucceeds(getBytes(ref(guest, 'avatars/alice/avatar.jpg')));
  });

  it('enforces owner-only access on /users, /recipes/private, /recipes/legacy, and /bites', async () => {
    await seedFile('users/alice/temp_recipe_parse/clip.mp4', 'vid', 'video/mp4');
    await seedFile('recipes/alice/private/secret.jpg', 'img', 'image/jpeg');
    await seedFile('recipes/alice/legacy.jpg', 'img', 'image/jpeg');
    await seedFile('bites/alice/clip.mp4', 'vid', 'video/mp4');

    const alice = authedStorage('alice');
    const bob = authedStorage('bob');

    // Unrelated signed-in user bob is denied reads, writes, and deletes
    await assertFails(getBytes(ref(bob, 'users/alice/temp_recipe_parse/clip.mp4')));
    await assertFails(getBytes(ref(bob, 'recipes/alice/private/secret.jpg')));
    await assertFails(getBytes(ref(bob, 'recipes/alice/legacy.jpg')));
    await assertFails(getBytes(ref(bob, 'bites/alice/clip.mp4')));
    await assertFails(
      uploadString(ref(bob, 'users/alice/tamper.txt'), 'bad', 'raw', {
        contentType: 'text/plain',
      }),
    );
    await assertFails(
      uploadString(ref(bob, 'recipes/alice/private/tamper.jpg'), 'bad', 'raw', {
        contentType: 'image/jpeg',
      }),
    );
    await assertFails(deleteObject(ref(bob, 'users/alice/temp_recipe_parse/clip.mp4')));
    await assertFails(deleteObject(ref(bob, 'recipes/alice/private/secret.jpg')));
    await assertFails(deleteObject(ref(bob, 'bites/alice/clip.mp4')));

    // Owner alice can read, write, and delete
    await assertSucceeds(getBytes(ref(alice, 'users/alice/temp_recipe_parse/clip.mp4')));
    await assertSucceeds(getBytes(ref(alice, 'recipes/alice/private/secret.jpg')));
    await assertSucceeds(getBytes(ref(alice, 'recipes/alice/legacy.jpg')));
    await assertSucceeds(getBytes(ref(alice, 'bites/alice/clip.mp4')));
    await assertSucceeds(deleteObject(ref(alice, 'bites/alice/clip.mp4')));
  });

  it('restricts /chat_rooms/{roomId} reads and writes to verified room participants', async () => {
    await seedChatRoom('room_1', ['alice', 'charlie']);
    await seedFile('chat_rooms/room_1/alice/msg.jpg', 'img', 'image/jpeg');
    await seedFile('chat_rooms/room_1/avatar.jpg', 'img', 'image/jpeg');

    const alice = authedStorage('alice');
    const charlie = authedStorage('charlie');
    const bob = authedStorage('bob');

    // Non-participant bob is denied
    await assertFails(getBytes(ref(bob, 'chat_rooms/room_1/alice/msg.jpg')));
    await assertFails(getBytes(ref(bob, 'chat_rooms/room_1/avatar.jpg')));
    await assertFails(
      uploadString(ref(bob, 'chat_rooms/room_1/bob/tamper.jpg'), 'bad', 'raw', {
        contentType: 'image/jpeg',
      }),
    );
    await assertFails(
      uploadString(ref(bob, 'chat_rooms/room_1/tamper_avatar.jpg'), 'bad', 'raw', {
        contentType: 'image/jpeg',
      }),
    );
    await assertFails(deleteObject(ref(bob, 'chat_rooms/room_1/alice/msg.jpg')));

    // Participant charlie can read room media, cannot overwrite/delete alice's scoped upload
    await assertSucceeds(getBytes(ref(charlie, 'chat_rooms/room_1/alice/msg.jpg')));
    await assertSucceeds(getBytes(ref(charlie, 'chat_rooms/room_1/avatar.jpg')));
    await assertFails(
      uploadString(ref(charlie, 'chat_rooms/room_1/alice/spoof.jpg'), 'bad', 'raw', {
        contentType: 'image/jpeg',
      }),
    );
    await assertFails(deleteObject(ref(charlie, 'chat_rooms/room_1/alice/msg.jpg')));

    // Participant alice can upload and delete her own scoped upload
    await assertSucceeds(
      uploadString(ref(alice, 'chat_rooms/room_1/alice/msg2.jpg'), 'ok', 'raw', {
        contentType: 'image/jpeg',
      }),
    );
    await assertSucceeds(deleteObject(ref(alice, 'chat_rooms/room_1/alice/msg2.jpg')));
  });

  it('enforces video MIME type on /bites/{userId}/{fileName}', async () => {
    const alice = authedStorage('alice');

    await assertFails(
      uploadString(ref(alice, 'bites/alice/not_video.txt'), 'plain', 'raw', {
        contentType: 'text/plain',
      }),
    );
    await assertSucceeds(
      uploadString(ref(alice, 'bites/alice/clip.mp4'), 'video', 'raw', {
        contentType: 'video/mp4',
      }),
    );
  });
});
