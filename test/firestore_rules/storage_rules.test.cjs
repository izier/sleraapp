const fs = require('node:fs');
const path = require('node:path');
const {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} = require('@firebase/rules-unit-testing');
const {
  ref,
  uploadString,
  getBytes,
  deleteObject,
} = require('firebase/storage');

const projectId = 'demo-slera-storage-test';

describe('Firebase Storage Security Rules Tests', function () {
  this.timeout(30000);

  let testEnv;

  before(async () => {
    testEnv = await initializeTestEnvironment({
      projectId,
      storage: {
        rules: fs.readFileSync(
          path.join(__dirname, '..', '..', 'storage.rules'),
          'utf8',
        ),
      },
    });
  });

  beforeEach(async () => {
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

  it('blocks unauthenticated reads on /users and /chat_rooms while keeping /recipes and /avatars public', async () => {
    await seedFile('users/alice/private.jpg', 'img', 'image/jpeg');
    await seedFile('chat_rooms/room_1/alice/photo.jpg', 'img', 'image/jpeg');
    await seedFile('recipes/alice/dish.jpg', 'img', 'image/jpeg');
    await seedFile('avatars/alice/avatar.jpg', 'img', 'image/jpeg');

    const guest = unauthedStorage();
    await assertFails(getBytes(ref(guest, 'users/alice/private.jpg')));
    await assertFails(getBytes(ref(guest, 'chat_rooms/room_1/alice/photo.jpg')));
    await assertSucceeds(getBytes(ref(guest, 'recipes/alice/dish.jpg')));
    await assertSucceeds(getBytes(ref(guest, 'avatars/alice/avatar.jpg')));
  });

  it('allows authenticated reads on /users and /chat_rooms while enforcing owner-only writes and deletes', async () => {
    await seedFile('users/alice/note.txt', 'hello', 'text/plain');
    await seedFile('chat_rooms/room_1/alice/msg.jpg', 'img', 'image/jpeg');

    const alice = authedStorage('alice');
    const bob = authedStorage('bob');

    await assertSucceeds(getBytes(ref(bob, 'users/alice/note.txt')));
    await assertSucceeds(getBytes(ref(bob, 'chat_rooms/room_1/alice/msg.jpg')));

    await assertFails(
      uploadString(ref(bob, 'users/alice/tamper.txt'), 'bad', 'raw', {
        contentType: 'text/plain',
      }),
    );
    await assertFails(deleteObject(ref(bob, 'users/alice/note.txt')));

    await assertFails(
      uploadString(ref(bob, 'chat_rooms/room_1/alice/tamper.jpg'), 'bad', 'raw', {
        contentType: 'image/jpeg',
      }),
    );
    await assertFails(deleteObject(ref(bob, 'chat_rooms/room_1/alice/msg.jpg')));

    await assertSucceeds(
      uploadString(ref(alice, 'chat_rooms/room_1/alice/msg2.jpg'), 'ok', 'raw', {
        contentType: 'image/jpeg',
      }),
    );
    await assertSucceeds(deleteObject(ref(alice, 'chat_rooms/room_1/alice/msg2.jpg')));
  });

  it('enforces video MIME type and owner-only create/delete on /bites/{userId}/{fileName}', async () => {
    const alice = authedStorage('alice');
    const bob = authedStorage('bob');

    await assertFails(
      uploadString(ref(alice, 'bites/alice/not_video.txt'), 'plain', 'raw', {
        contentType: 'text/plain',
      }),
    );
    await assertFails(
      uploadString(ref(bob, 'bites/alice/spoof.mp4'), 'video', 'raw', {
        contentType: 'video/mp4',
      }),
    );
    await assertSucceeds(
      uploadString(ref(alice, 'bites/alice/clip.mp4'), 'video', 'raw', {
        contentType: 'video/mp4',
      }),
    );

    await assertFails(deleteObject(ref(bob, 'bites/alice/clip.mp4')));
    await assertSucceeds(deleteObject(ref(alice, 'bites/alice/clip.mp4')));
  });
});
