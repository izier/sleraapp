const {describe, it, beforeEach} = require("node:test");
const assert = require("node:assert/strict");
const crypto = require("node:crypto");

const {
  DEFAULT_REWARDED_CREDITS_PER_AD,
  DEFAULT_REWARDED_DAILY_CAP,
  DEFAULT_REWARDED_MONTHLY_CAP,
  extractVerifiableSsvPayload,
  verifyAdMobSsvSignature,
  fetchAdMobVerifierKeys,
  processAdMobSsvReward,
  resetVerifierKeysCacheForTesting,
} = require("../src/ad_rewards");

/**
 * Minimal in-memory Firestore mock supporting collections, docs, and transactions.
 */
class FakeDocRef {
  /**
   * @param {FakeFirestore} store Store instance.
   * @param {string} path Document path.
   */
  constructor(store, path) {
    this.store = store;
    this.path = path;
    const parts = path.split("/");
    this.id = parts[parts.length - 1];
  }

  /**
   * @param {string} name Subcollection name.
   * @return {FakeCollectionRef}
   */
  collection(name) {
    return new FakeCollectionRef(this.store, `${this.path}/${name}`);
  }
}

/**
 * Minimal Firestore collection mock.
 */
class FakeCollectionRef {
  /**
   * @param {FakeFirestore} store Store instance.
   * @param {string} path Collection path.
   */
  constructor(store, path) {
    this.store = store;
    this.path = path;
  }

  /**
   * @param {string} id Document id.
   * @return {FakeDocRef}
   */
  doc(id) {
    return new FakeDocRef(this.store, `${this.path}/${id}`);
  }
}

/**
 * In-memory transactional Firestore mock for SSV tests.
 */
class FakeFirestore {
  /**
   * Initializes store map.
   */
  constructor() {
    this.docs = new Map();
  }

  /**
   * @param {string} path Document path.
   * @param {Object} data Document data.
   */
  seed(path, data) {
    this.docs.set(path, {...data});
  }

  /**
   * @param {string} path Document path.
   * @return {Object|undefined}
   */
  read(path) {
    return this.docs.get(path);
  }

  /**
   * @param {string} name Root collection name.
   * @return {FakeCollectionRef}
   */
  collection(name) {
    return new FakeCollectionRef(this, name);
  }

  /**
   * Runs a simple transactional block against the in-memory store.
   * @param {Function} fn Transaction callback.
   * @return {Promise<*>}
   */
  async runTransaction(fn) {
    const writes = [];
    const tx = {
      getAll: async (...refs) =>
        refs.map((ref) => {
          const data = this.docs.get(ref.path);
          return {
            exists: Boolean(data),
            id: ref.id,
            data: () => (data ? {...data} : undefined),
          };
        }),
      set: (ref, payload, opts) => {
        writes.push({ref, payload, merge: Boolean(opts && opts.merge)});
      },
    };
    const result = await fn(tx);
    for (const write of writes) {
      const prev = write.merge ? (this.docs.get(write.ref.path) || {}) : {};
      this.docs.set(write.ref.path, {...prev, ...write.payload});
    }
    return result;
  }
}

/**
 * Signs an AdMob-style SSV query payload using ECDSA P-256 SHA-256.
 * @param {string} queryWithoutSig Query parameters prior to signature.
 * @param {string} keyId Verifier key id.
 * @param {string} privateKeyPem ECDSA P-256 private key PEM.
 * @return {string} Full callback path with query parameters.
 */
function buildSignedSsvUrl(queryWithoutSig, keyId, privateKeyPem) {
  const verifiablePayload = extractVerifiableSsvPayload(
      `/admobssvcallback?${queryWithoutSig}&signature=placeholder&key_id=${keyId}`,
  );
  const sigBase64 = crypto
      .sign("sha256", Buffer.from(verifiablePayload, "utf8"), privateKeyPem)
      .toString("base64url");
  return `/admobssvcallback?${queryWithoutSig}&signature=${sigBase64}&key_id=${keyId}`;
}

describe("AdMob Rewarded SSV verification & ledger", () => {
  const keyId = "3335741209";
  let publicKeyPem;
  let privateKeyPem;

  beforeEach(() => {
    resetVerifierKeysCacheForTesting();
    const pair = crypto.generateKeyPairSync("ec", {namedCurve: "prime256v1"});
    publicKeyPem = pair.publicKey.export({type: "spki", format: "pem"});
    privateKeyPem = pair.privateKey.export({type: "pkcs8", format: "pem"});
  });

  it("verifies valid ECDSA P-256 SSV callbacks and rejects tampered queries or keys", () => {
    const customData = encodeURIComponent(
        JSON.stringify({accountId: "user_u1", placement: "recipe_import"}),
    );
    const unsigned =
      `ad_network=5450213213286189&ad_unit=ca-app-pub-test/rewarded` +
      `&custom_data=${customData}&reward_amount=2&reward_item=ai_credits` +
      `&timestamp=1795400000000&transaction_id=tx_001&user_id=user_1`;

    const fullUrl = buildSignedSsvUrl(unsigned, keyId, privateKeyPem);
    const parsedUrl = new URL(`https://example.com${fullUrl}`);
    const signature = parsedUrl.searchParams.get("signature");
    const keysMap = {[keyId]: publicKeyPem};

    assert.equal(
        verifyAdMobSsvSignature({rawUrl: fullUrl, signature, keyId, keysMap}),
        true,
    );

    const tamperedUrl = fullUrl.replace("user_id=user_1", "user_id=attacker");
    assert.equal(
        verifyAdMobSsvSignature({rawUrl: tamperedUrl, signature, keyId, keysMap}),
        false,
    );

    assert.equal(
        verifyAdMobSsvSignature({
          rawUrl: fullUrl,
          signature,
          keyId: "999999",
          keysMap,
        }),
        false,
    );
  });

  it("caches verifier keys and supports forced cache-miss refresh", async () => {
    let fetchCalls = 0;
    const mockHttpGet = async () => {
      fetchCalls += 1;
      return {
        data: {
          keys: [{keyId, pem: publicKeyPem}],
        },
      };
    };

    const first = await fetchAdMobVerifierKeys({
      httpGet: mockHttpGet,
      nowMs: 1000,
    });
    const second = await fetchAdMobVerifierKeys({
      httpGet: mockHttpGet,
      nowMs: 2000,
    });
    assert.equal(fetchCalls, 1);
    assert.equal(first[keyId], publicKeyPem.trim());
    assert.equal(second[keyId], publicKeyPem.trim());

    await fetchAdMobVerifierKeys({
      httpGet: mockHttpGet,
      nowMs: 3000,
      forceRefresh: true,
    });
    assert.equal(fetchCalls, 2);
  });

  it("grants bonusCredits atomically, enforces idempotency, 2/day cap, and 15/month cap", async () => {
    const store = new FakeFirestore();
    store.seed("users/u_free", {
      subscriptionTier: "free",
    });

    const resolveAccount = async (uid) => ({
      accountId: `user_${uid}`,
      ownerType: "user",
      ownerId: uid,
      tier: "free",
      entitlement: {
        monthlyCredits: 10,
        dailyGuardrail: 3,
        maxAccounts: 1,
        maxKitchens: 1,
      },
    });
    const nowMs = Date.UTC(2026, 10, 23, 3, 0, 0);

    const firstOutcome = await processAdMobSsvReward(
        {
          user_id: "u_free",
          transaction_id: "tx_day_1",
          ad_unit: "ca-app-pub-prod/rewarded",
          key_id: keyId,
          custom_data: JSON.stringify({placement: "recipe_import"}),
        },
        {
          dbInstance: store,
          nowMs,
          resolveCreditAccount: resolveAccount,
          serverTimestamp: () => "TS",
          env: {ADMOB_REWARDED_AD_UNIT_IDS: "ca-app-pub-prod/rewarded"},
        },
    );

    assert.equal(DEFAULT_REWARDED_CREDITS_PER_AD, 1);
    assert.equal(DEFAULT_REWARDED_DAILY_CAP, 2);
    assert.equal(DEFAULT_REWARDED_MONTHLY_CAP, 15);
    assert.equal(firstOutcome.ok, true);
    assert.equal(firstOutcome.creditsGranted, 1);
    assert.equal(firstOutcome.bonusCredits, 1);
    assert.equal(firstOutcome.rewardedAdsToday, 1);
    assert.equal(firstOutcome.rewardedAdsThisMonth, 1);

    const accountDoc = store.read("ai_credit_accounts/user_u_free");
    assert.equal(accountDoc.bonusCredits, 1);
    assert.equal(accountDoc.rewardedAdsToday, 1);
    assert.equal(accountDoc.rewardedAdsThisMonth, 1);
    assert.ok(store.read("ai_credit_accounts/user_u_free/grants/admob_tx_day_1"));
    assert.equal(store.read("ad_reward_events/tx_day_1").status, "credited");

    // Replay with the same transaction_id must be idempotent.
    const dupOutcome = await processAdMobSsvReward(
        {
          user_id: "u_free",
          transaction_id: "tx_day_1",
          ad_unit: "ca-app-pub-prod/rewarded",
          key_id: keyId,
        },
        {
          dbInstance: store,
          nowMs,
          resolveCreditAccount: resolveAccount,
          serverTimestamp: () => "TS",
        },
    );
    assert.equal(dupOutcome.duplicate, true);
    assert.equal(dupOutcome.creditsGranted, 0);
    assert.equal(store.read("ai_credit_accounts/user_u_free").bonusCredits, 1);

    // Fill remaining daily slot (cap = 2).
    for (let i = 2; i <= DEFAULT_REWARDED_DAILY_CAP; i += 1) {
      const r = await processAdMobSsvReward(
          {
            user_id: "u_free",
            transaction_id: `tx_day_${i}`,
            ad_unit: "ca-app-pub-prod/rewarded",
          },
          {
            dbInstance: store,
            nowMs,
            resolveCreditAccount: resolveAccount,
            serverTimestamp: () => "TS",
          },
      );
      assert.equal(r.creditsGranted, 1);
    }

    // 3rd rewarded ad on the same UTC day must be capped with 0 extra credits.
    const capped = await processAdMobSsvReward(
        {
          user_id: "u_free",
          transaction_id: "tx_day_3",
          ad_unit: "ca-app-pub-prod/rewarded",
        },
        {
          dbInstance: store,
          nowMs,
          resolveCreditAccount: resolveAccount,
          serverTimestamp: () => "TS",
        },
    );
    assert.equal(capped.ok, true);
    assert.equal(capped.capReached, true);
    assert.equal(capped.monthlyCapReached, false);
    assert.equal(capped.creditsGranted, 0);
    assert.equal(
        store.read("ai_credit_accounts/user_u_free").bonusCredits,
        DEFAULT_REWARDED_CREDITS_PER_AD * DEFAULT_REWARDED_DAILY_CAP,
    );
    assert.equal(store.read("ad_reward_events/tx_day_3").status, "cap_reached");

    // Monthly cap reached (15/month) blocks grants even on a fresh UTC day.
    const nextDayMs = Date.UTC(2026, 10, 24, 3, 0, 0);
    store.seed("ai_credit_accounts/user_u_free", {
      ...store.read("ai_credit_accounts/user_u_free"),
      rewardedAdMonthId: "2026-11",
      rewardedAdsThisMonth: DEFAULT_REWARDED_MONTHLY_CAP,
    });
    const monthlyCapped = await processAdMobSsvReward(
        {
          user_id: "u_free",
          transaction_id: "tx_month_cap",
          ad_unit: "ca-app-pub-prod/rewarded",
        },
        {
          dbInstance: store,
          nowMs: nextDayMs,
          resolveCreditAccount: resolveAccount,
          serverTimestamp: () => "TS",
        },
    );
    assert.equal(monthlyCapped.ok, true);
    assert.equal(monthlyCapped.capReached, true);
    assert.equal(monthlyCapped.monthlyCapReached, true);
    assert.equal(monthlyCapped.creditsGranted, 0);

    // Unrecognized ad_unit fails allowlist check with 403.
    const rejectedUnit = await processAdMobSsvReward(
        {
          user_id: "u_free",
          transaction_id: "tx_bad_unit",
          ad_unit: "ca-app-pub-other/unit",
        },
        {
          dbInstance: store,
          nowMs,
          resolveCreditAccount: resolveAccount,
          env: {ADMOB_REWARDED_AD_UNIT_IDS: "ca-app-pub-prod/rewarded"},
        },
    );
    assert.equal(rejectedUnit.ok, false);
    assert.equal(rejectedUnit.status, 403);
    assert.equal(rejectedUnit.reason, "invalid_ad_unit");
  });
});
