const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const {describe, it} = require("node:test");
const {
  DAY_MS,
  REVERSE_TRIAL_PRODUCT_ID,
  REVERSE_TRIAL_PROVIDER,
  effectiveSubscriptionTier,
  resolveReverseTrialConfig,
} = require("../src/config");
const {
  normalizeEmailForTrialHash,
  hashReverseTrialEmail,
  reverseTrialMarkerIds,
  hasActivePaidSubscription,
  grantReverseTrialForUser,
} = require("../src/billing");

/**
 * Creates an in-memory Firestore mock supporting doc(), collection(), and transactions.
 * @param {Object=} initialDocs Map of document path to initial data.
 * @return {Object}
 */
function createMockFirestore(initialDocs = {}) {
  const store = new Map(Object.entries(initialDocs));

  /**
   * Builds a mock Firestore DocumentReference.
   * @param {string} path Document path.
   * @return {Object}
   */
  function makeRef(path) {
    return {
      path,
      id: path.split("/").pop(),
      collection(name) {
        return {
          doc(id) {
            return makeRef(`${path}/${name}/${id}`);
          },
        };
      },
    };
  }

  return {
    store,
    collection(name) {
      return {
        doc(id) {
          return makeRef(`${name}/${id}`);
        },
      };
    },
    async runTransaction(fn) {
      const tx = {
        async get(ref) {
          const exists = store.has(ref.path);
          const value = exists ? store.get(ref.path) : undefined;
          return {
            exists,
            data: () => (value ? {...value} : undefined),
          };
        },
        set(ref, data, opts = {}) {
          if (opts && opts.merge && store.has(ref.path)) {
            store.set(ref.path, {...store.get(ref.path), ...data});
          } else {
            store.set(ref.path, {...data});
          }
        },
      };
      return fn(tx);
    },
  };
}

describe("14-Day Plus Reverse Trial Lifecycle & Anti-Abuse Guardrails", () => {
  it("resolves default and overridden reverse trial config flags", () => {
    const defaults = resolveReverseTrialConfig({});
    assert.equal(defaults.feature_reverse_trial_enabled, true);
    assert.equal(defaults.reverse_trial_days, 14);

    const disabled = resolveReverseTrialConfig({FEATURE_REVERSE_TRIAL_ENABLED: "false"});
    assert.equal(disabled.feature_reverse_trial_enabled, false);

    const customDays = resolveReverseTrialConfig({}, {
      feature_reverse_trial_enabled: true,
      reverse_trial_days: 7,
    });
    assert.equal(customDays.feature_reverse_trial_enabled, true);
    assert.equal(customDays.reverse_trial_days, 7);
  });

  it("grants 14-day Plus Reverse Trial with whitelisted fields and idempotency markers", async () => {
    const now = 1780000000000;
    const mockDb = createMockFirestore({
      "users/uid_new": {
        username: "new_cook",
        email: "New.Cook@Slera.app",
        subscriptionTier: "free",
      },
      "users_public/uid_new": {
        username: "new_cook",
        subscriptionTier: "free",
      },
    });
    const fakeTs = () => "SERVER_TS";

    const res = await grantReverseTrialForUser(
        {uid: "uid_new", email: "New.Cook@Slera.app"},
        {dbInstance: mockDb, nowMs: now, serverTimestamp: fakeTs},
    );

    assert.equal(res.ok, true);
    assert.equal(res.granted, true);
    assert.equal(res.alreadyClaimed, false);
    assert.equal(res.subscriptionTier, "plus");
    assert.equal(res.subscriptionStatus, "trialing");
    assert.equal(res.subscriptionProvider, REVERSE_TRIAL_PROVIDER);
    assert.equal(res.subscriptionProductId, REVERSE_TRIAL_PRODUCT_ID);
    assert.equal(res.subscriptionExpiresAtMillis, now + 14 * DAY_MS);

    const userDoc = mockDb.store.get("users/uid_new");
    assert.equal(userDoc.subscriptionTier, "plus");
    assert.equal(userDoc.subscriptionStatus, "trialing");
    assert.equal(userDoc.subscriptionProvider, "reverse_trial");
    assert.equal(userDoc.subscriptionProductId, "slera_reverse_trial_14d");
    assert.equal(userDoc.subscriptionExpiresAtMillis, now + 14 * DAY_MS);
    assert.equal(userDoc.subscriptionVerifiedAt, "SERVER_TS");

    const publicDoc = mockDb.store.get("users_public/uid_new");
    assert.equal(publicDoc.subscriptionTier, "plus");

    const expectedEmailHash = crypto
        .createHash("sha256")
        .update("new.cook@slera.app", "utf8")
        .digest("hex");
    assert.ok(mockDb.store.has("billing_events/reverse_trial_uid_uid_new"));
    assert.ok(mockDb.store.has(`billing_events/reverse_trial_email_${expectedEmailHash}`));

    // Re-claiming for the same UID is idempotent
    const second = await grantReverseTrialForUser(
        {uid: "uid_new", email: "New.Cook@Slera.app"},
        {dbInstance: mockDb, nowMs: now + 5000, serverTimestamp: fakeTs},
    );
    assert.equal(second.ok, true);
    assert.equal(second.granted, false);
    assert.equal(second.alreadyClaimed, true);
    assert.equal(second.reason, "already_claimed_uid");
    assert.equal(mockDb.store.get("users/uid_new").subscriptionExpiresAtMillis, now + 14 * DAY_MS);
  });

  it("Guardrail 1: normalizes email.trim().toLowerCase() before SHA-256 and blocks repeat email abuse", async () => {
    const now = 1780000000000;
    assert.equal(normalizeEmailForTrialHash("  Chef.One@Example.COM \n"), "chef.one@example.com");
    const hashA = hashReverseTrialEmail(normalizeEmailForTrialHash("  Chef.One@Example.COM "));
    const hashB = hashReverseTrialEmail(normalizeEmailForTrialHash("chef.one@example.com"));
    assert.equal(hashA, hashB);

    const mockDb = createMockFirestore({
      "users/uid_1": {username: "u1", email: "  Chef.One@Example.COM ", subscriptionTier: "free"},
      "users/uid_2": {username: "u2", email: "chef.one@example.com", subscriptionTier: "free"},
    });
    const fakeTs = () => "SERVER_TS";

    const first = await grantReverseTrialForUser(
        {uid: "uid_1", email: "  Chef.One@Example.COM "},
        {dbInstance: mockDb, nowMs: now, serverTimestamp: fakeTs},
    );
    assert.equal(first.granted, true);

    // Second account using same normalized email must be blocked by email anti-abuse marker
    const second = await grantReverseTrialForUser(
        {uid: "uid_2", email: "chef.one@example.com"},
        {dbInstance: mockDb, nowMs: now + 60000, serverTimestamp: fakeTs},
    );
    assert.equal(second.granted, false);
    assert.equal(second.alreadyClaimed, true);
    assert.equal(second.reason, "already_claimed_email");
    assert.equal(mockDb.store.get("users/uid_2").subscriptionTier, "free");
    assert.equal(mockDb.store.has("billing_events/reverse_trial_uid_uid_2"), false);
  });

  it("Guardrail 2: skips email-marker checks and writes when email is empty or anonymous (no sha256('') collision)", async () => {
    const now = 1780000000000;
    const emptyMarkers = reverseTrialMarkerIds("anon_1", "", false);
    assert.equal(emptyMarkers.uidMarkerId, "reverse_trial_uid_anon_1");
    assert.equal(emptyMarkers.emailMarkerId, null);

    const anonMarkers = reverseTrialMarkerIds("anon_2", "ignored@example.com", true);
    assert.equal(anonMarkers.uidMarkerId, "reverse_trial_uid_anon_2");
    assert.equal(anonMarkers.emailMarkerId, null);

    const emptySha256 = crypto.createHash("sha256").update("", "utf8").digest("hex");
    const mockDb = createMockFirestore({
      "users/anon_1": {username: "guest_1", email: "", subscriptionTier: "free"},
      "users/anon_2": {username: "guest_2", email: "   ", subscriptionTier: "free"},
    });
    const fakeTs = () => "SERVER_TS";

    const res1 = await grantReverseTrialForUser(
        {uid: "anon_1", email: "", isAnonymous: true},
        {dbInstance: mockDb, nowMs: now, serverTimestamp: fakeTs},
    );
    assert.equal(res1.granted, true);
    assert.equal(mockDb.store.has(`billing_events/reverse_trial_email_${emptySha256}`), false);

    // Second email-less/anonymous account must NOT collide on sha256("")
    const res2 = await grantReverseTrialForUser(
        {uid: "anon_2", email: "   ", isAnonymous: false},
        {dbInstance: mockDb, nowMs: now + 1000, serverTimestamp: fakeTs},
    );
    assert.equal(res2.granted, true);
    assert.equal(mockDb.store.has("billing_events/reverse_trial_uid_anon_1"), true);
    assert.equal(mockDb.store.has("billing_events/reverse_trial_uid_anon_2"), true);
    assert.equal(mockDb.store.has(`billing_events/reverse_trial_email_${emptySha256}`), false);
  });

  it("Guardrail 3: never overwrites an already-active paid RevenueCat or store subscription", async () => {
    const now = 1780000000000;
    const paidExp = now + 30 * DAY_MS;
    const mockDb = createMockFirestore({
      "users/uid_paid": {
        username: "pro_cook",
        email: "pro@slera.app",
        subscriptionTier: "pro",
        subscriptionStatus: "active",
        subscriptionProvider: "revenuecat",
        subscriptionProductId: "slera_pro_annual",
        subscriptionExpiresAtMillis: paidExp,
      },
      "users_public/uid_paid": {
        username: "pro_cook",
        subscriptionTier: "pro",
      },
    });
    const fakeTs = () => "SERVER_TS";

    assert.equal(hasActivePaidSubscription(mockDb.store.get("users/uid_paid"), now), true);

    const res = await grantReverseTrialForUser(
        {uid: "uid_paid", email: "pro@slera.app"},
        {dbInstance: mockDb, nowMs: now, serverTimestamp: fakeTs},
    );

    assert.equal(res.ok, true);
    assert.equal(res.granted, false);
    assert.equal(res.reason, "active_subscription_exists");
    assert.equal(res.subscriptionTier, "pro");
    assert.equal(mockDb.store.get("users/uid_paid").subscriptionTier, "pro");
    assert.equal(mockDb.store.get("users/uid_paid").subscriptionStatus, "active");
    assert.equal(mockDb.store.get("users/uid_paid").subscriptionProvider, "revenuecat");
    assert.equal(mockDb.store.get("users/uid_paid").subscriptionExpiresAtMillis, paidExp);
    assert.equal(mockDb.store.get("users_public/uid_paid").subscriptionTier, "pro");
    assert.equal(mockDb.store.has("billing_events/reverse_trial_uid_uid_paid"), false);
  });

  it("respects feature_reverse_trial_enabled = false and missing user docs", async () => {
    const now = 1780000000000;
    const mockDb = createMockFirestore({
      "users/uid_disabled": {username: "u", email: "u@slera.app", subscriptionTier: "free"},
    });

    const disabledRes = await grantReverseTrialForUser(
        {uid: "uid_disabled", email: "u@slera.app"},
        {
          dbInstance: mockDb,
          nowMs: now,
          reverseTrialConfig: {feature_reverse_trial_enabled: false, reverse_trial_days: 14},
        },
    );
    assert.equal(disabledRes.granted, false);
    assert.equal(disabledRes.reason, "reverse_trial_disabled");
    assert.equal(mockDb.store.get("users/uid_disabled").subscriptionTier, "free");

    const missingUserRes = await grantReverseTrialForUser(
        {uid: "uid_missing", email: "missing@slera.app"},
        {dbInstance: mockDb, nowMs: now},
    );
    assert.equal(missingUserRes.ok, false);
    assert.equal(missingUserRes.status, 404);
    assert.equal(missingUserRes.reason, "user_not_found");
  });

  it("reverts trialing to free at exact expiry with zero grace buffer unless paid RevenueCat is active", () => {
    const now = 1780000000000;
    const expiresAt = now + 14 * DAY_MS;
    const trialUser = {
      subscriptionTier: "plus",
      subscriptionStatus: "trialing",
      subscriptionProvider: "reverse_trial",
      subscriptionExpiresAtMillis: expiresAt,
    };

    assert.equal(effectiveSubscriptionTier(trialUser, expiresAt - 1), "plus");
    assert.equal(effectiveSubscriptionTier(trialUser, expiresAt), "free");
    assert.equal(effectiveSubscriptionTier(trialUser, expiresAt + 1000), "free");

    // Once user converts via RevenueCat, status is active with paid expiry
    const convertedUser = {
      ...trialUser,
      subscriptionTier: "pro",
      subscriptionStatus: "active",
      subscriptionProvider: "revenuecat",
      subscriptionExpiresAtMillis: expiresAt + 30 * DAY_MS,
    };
    assert.equal(effectiveSubscriptionTier(convertedUser, expiresAt + 1000), "pro");
  });
});
