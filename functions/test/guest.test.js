const test = require("node:test");
const assert = require("node:assert/strict");
const {
  GUEST_AI_LIMIT,
  GUEST_INACTIVITY_DAYS,
  isAnonymousGuestToken,
  extractIpPrefix,
  hashGuestDeviceKey,
  buildGuestDeviceKeys,
  consumeGuestAiQuota,
  refundGuestAiQuota,
} = require("../src/guest");

/**
 * Creates an in-memory Firestore fake supporting transactions for unit tests.
 * @return {Object}
 */
function createFakeFirestore() {
  const store = new Map();

  /**
   * Builds a mock Firestore document reference.
   * @param {string} path Document path.
   * @return {Object}
   */
  function getDocRef(path) {
    return {
      path,
      collection(sub) {
        return {
          doc(id = `auto_${store.size + 1}`) {
            return getDocRef(`${path}/${sub}/${id}`);
          },
        };
      },
    };
  }

  /**
   * Builds a mock Firestore snapshot.
   * @param {string} path Document path.
   * @return {Object}
   */
  function snapshotFor(path) {
    const exists = store.has(path);
    return {
      exists,
      data: () => (exists ? structuredClone(store.get(path)) : undefined),
    };
  }

  return {
    store,
    collection(name) {
      return {
        doc(id = `auto_${store.size + 1}`) {
          return getDocRef(`${name}/${id}`);
        },
      };
    },
    async runTransaction(fn) {
      const tx = {
        get: async (ref) => snapshotFor(ref.path),
        set: (ref, data, opts = {}) => {
          if (opts.merge && store.has(ref.path)) {
            store.set(ref.path, {...store.get(ref.path), ...structuredClone(data)});
          } else {
            store.set(ref.path, structuredClone(data));
          }
        },
        update: (ref, data) => {
          const prev = store.get(ref.path) || {};
          store.set(ref.path, {...prev, ...structuredClone(data)});
        },
      };
      return fn(tx);
    },
  };
}

test("uses 6-month (180-day) guest inactivity default", () => {
  assert.equal(GUEST_INACTIVITY_DAYS, 180);
  assert.equal(GUEST_AI_LIMIT, 1);
});

test("detects anonymous guest tokens and hashes device/IP prefixes safely", () => {
  assert.equal(isAnonymousGuestToken({firebase: {sign_in_provider: "anonymous"}}), true);
  assert.equal(isAnonymousGuestToken({firebase: {sign_in_provider: "google.com"}}), false);
  assert.equal(extractIpPrefix("203.0.113.88, 10.0.0.1"), "203.0.113.0/24");
  assert.equal(extractIpPrefix("2001:db8:abcd:9999::1"), "2001:db8:abcd::/48");
  const k1 = hashGuestDeviceKey("token", "dt_1234567890abcdef", "test-salt");
  const k2 = hashGuestDeviceKey("token", "dt_1234567890abcdef", "test-salt");
  assert.equal(k1, k2);
  assert.equal(
      buildGuestDeviceKeys({
        deviceToken: "dt_1234567890abcdef",
        fingerprint: "fp_12345678",
        ip: "198.51.100.5",
        salt: "test-salt",
      }).length,
      2,
  );
});

test("enforces 1-use AI quota per guest and blocks new guest on same device", async () => {
  const fakeDb = createFakeFirestore();
  const now = new Date("2026-12-27T00:00:00Z");

  // 1st call succeeds
  const first = await consumeGuestAiQuota({
    dbInstance: fakeDb,
    uid: "guest_a",
    action: "recipe_web_import",
    sourceId: "https://example.com/recipe",
    deviceToken: "dt_shared_device_abc123",
    fingerprint: "fp_shared_browser_xyz",
    ip: "203.0.113.10",
    now,
    guestAiEnabledOverride: true,
    salt: "test-salt",
  });
  assert.equal(first.allowed, true);
  assert.equal(first.remaining, 0);

  // 2nd call on same account fails with GUEST_AI_LIMIT_REACHED
  const second = await consumeGuestAiQuota({
    dbInstance: fakeDb,
    uid: "guest_a",
    action: "recipe_web_import",
    deviceToken: "dt_shared_device_abc123",
    fingerprint: "fp_shared_browser_xyz",
    ip: "203.0.113.10",
    now,
    guestAiEnabledOverride: true,
    salt: "test-salt",
  });
  assert.equal(second.allowed, false);
  assert.equal(second.code, "GUEST_AI_LIMIT_REACHED");

  // Fresh anonymous UID from same device is also blocked
  const bypass = await consumeGuestAiQuota({
    dbInstance: fakeDb,
    uid: "guest_b",
    action: "recipe_web_import",
    deviceToken: "dt_shared_device_abc123",
    fingerprint: "fp_shared_browser_xyz",
    ip: "203.0.113.10",
    now,
    guestAiEnabledOverride: true,
    salt: "test-salt",
  });
  assert.equal(bypass.allowed, false);
  assert.equal(bypass.code, "GUEST_AI_LIMIT_REACHED");
  assert.equal(bypass.blockedByDevice, true);

  // Refund releases slot on failed call
  await refundGuestAiQuota({
    dbInstance: fakeDb,
    uid: "guest_a",
    ledgerId: first.ledgerId,
    deviceKeys: first.deviceKeys,
    now,
  });

  const retryAfterRefund = await consumeGuestAiQuota({
    dbInstance: fakeDb,
    uid: "guest_a",
    action: "recipe_web_import",
    deviceToken: "dt_shared_device_abc123",
    fingerprint: "fp_shared_browser_xyz",
    ip: "203.0.113.10",
    now,
    guestAiEnabledOverride: true,
    salt: "test-salt",
  });
  assert.equal(retryAfterRefund.allowed, true);
});

test("respects Remote Config kill-switch for guest AI calls", async () => {
  const fakeDb = createFakeFirestore();
  const disabled = await consumeGuestAiQuota({
    dbInstance: fakeDb,
    uid: "guest_disabled",
    action: "recipe_web_import",
    guestAiEnabledOverride: false,
  });
  assert.equal(disabled.allowed, false);
  assert.equal(disabled.code, "GUEST_AI_DISABLED");
  assert.equal(disabled.status, 503);
});
