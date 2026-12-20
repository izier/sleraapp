const assert = require("node:assert/strict");
const {describe, it} = require("node:test");
const {
  assertSafeExternalUrl,
  safeAxiosGet,
  isDisallowedIp,
} = require("../src/url_safety");
const {
  consumeOrSpendAiCredit,
} = require("../src/ai_credits");

/**
 * In-memory Firestore mock for AI credit consumption & replay tests.
 * @param {Object=} initialDocs Map of path to document data.
 * @return {Object}
 */
function createMockDb(initialDocs = {}) {
  const store = new Map(Object.entries(initialDocs));

  /**
   * Builds a mock DocumentReference.
   * @param {string} path Doc path.
   * @return {Object}
   */
  function makeRef(path) {
    return {
      path,
      id: path.split("/").pop(),
      collection(name) {
        return {
          doc(id = `auto_${store.size + 1}`) {
            return makeRef(`${path}/${name}/${id}`);
          },
        };
      },
      async get() {
        const exists = store.has(path);
        const val = exists ? store.get(path) : undefined;
        return {exists, data: () => (val ? {...val} : undefined)};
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
          return ref.get();
        },
        async getAll(...refs) {
          return Promise.all(refs.map((r) => r.get()));
        },
        set(ref, data, opts = {}) {
          if (opts && opts.merge && store.has(ref.path)) {
            store.set(ref.path, {...store.get(ref.path), ...data});
          } else {
            store.set(ref.path, {...data});
          }
        },
        update(ref, data) {
          const prev = store.get(ref.path) || {};
          store.set(ref.path, {...prev, ...data});
        },
      };
      return fn(tx);
    },
  };
}

describe("SSRF URL safety & AI credit enforcement", () => {
  it("blocks private, loopback, metadata, reserved IPv4/IPv6, and non-HTTP URLs", async () => {
    const blockedUrls = [
      "http://127.0.0.1/admin",
      "http://169.254.169.254/latest/meta-data/",
      "http://10.0.0.5/internal",
      "http://172.16.0.1/",
      "http://192.168.1.1/",
      "http://[::1]/",
      "http://[::ffff:169.254.169.254]/latest/meta-data/",
      "http://metadata.google.internal/computeMetadata/v1/",
      "http://localhost:8080/",
      "file:///etc/passwd",
      "ftp://example.com/recipe.txt",
      "https://user:pass@example.com/recipe",
    ];
    for (const url of blockedUrls) {
      await assert.rejects(() => assertSafeExternalUrl(url));
    }

    assert.equal(isDisallowedIp("93.184.216.34"), false);
    assert.equal(isDisallowedIp("100.64.0.1"), true);
    assert.equal(isDisallowedIp("fe80::1"), true);
    assert.equal(isDisallowedIp("fc00::1"), true);

    await assert.rejects(() =>
      assertSafeExternalUrl("https://attacker.example/rebind", async () => [
        {address: "93.184.216.34", family: 4},
        {address: "169.254.169.254", family: 4},
      ]),
    );
  });

  it("blocks redirects to internal IPs inside safeAxiosGet", async () => {
    let calls = 0;
    const mockHttp = {
      get: async () => {
        calls++;
        return {
          status: 302,
          headers: {location: "http://169.254.169.254/latest/meta-data/"},
          data: {},
        };
      },
    };
    await assert.rejects(() =>
      safeAxiosGet(
          "https://public.example/recipe",
          {maxRedirects: 3},
          {
            httpClient: mockHttp,
            dnsLookup: async () => [{address: "93.184.216.34", family: 4}],
          },
      ),
    );
    assert.equal(calls, 1);
  });

  it("accepts a valid client-spent ledger entry once and rejects replay", async () => {
    const accountId = "user_u1";
    const periodId = "2026-12";
    const ledgerId = "led_1";
    const mockDb = createMockDb({
      [`ai_credit_accounts/${accountId}`]: {ownerType: "user", ownerId: "u1", bonusCredits: 0},
      [`ai_credit_accounts/${accountId}/periods/${periodId}/ledger/${ledgerId}`]: {
        userId: "u1",
        status: "spent",
        cost: 1,
      },
    });
    const fakeResolve = async () => ({
      accountId,
      ownerType: "user",
      ownerId: "u1",
      tier: "free",
      entitlement: {monthlyCredits: 15, dailyGuardrail: 5, maxAccounts: 1, maxKitchens: 1},
    });

    const first = await consumeOrSpendAiCredit({
      dbInstance: mockDb,
      uid: "u1",
      action: "recipe_web_import",
      creditLedgerId: ledgerId,
      creditAccountId: accountId,
      creditPeriodId: periodId,
      resolveAccount: fakeResolve,
      canAccessAccount: async () => true,
      serverTimestamp: () => "TS",
    });
    assert.equal(first.allowed, true);
    assert.equal(first.spentByServer, false);

    const replay = await consumeOrSpendAiCredit({
      dbInstance: mockDb,
      uid: "u1",
      action: "recipe_web_import",
      creditLedgerId: ledgerId,
      creditAccountId: accountId,
      creditPeriodId: periodId,
      resolveAccount: fakeResolve,
      canAccessAccount: async () => true,
      serverTimestamp: () => "TS",
    });
    assert.equal(replay.allowed, false);
    assert.equal(replay.status, 402);
    assert.equal(replay.reason, "ledger_already_consumed");
  });

  it("spends server-side when no creditLedgerId is provided and denies when exhausted", async () => {
    const mockDb = createMockDb();
    const fakeResolve = async () => ({
      accountId: "user_u2",
      ownerType: "user",
      ownerId: "u2",
      tier: "free",
      entitlement: {monthlyCredits: 1, dailyGuardrail: 5, maxAccounts: 1, maxKitchens: 1},
    });

    const spent = await consumeOrSpendAiCredit({
      dbInstance: mockDb,
      uid: "u2",
      action: "recipe_web_import",
      resolveAccount: fakeResolve,
      canAccessAccount: async () => true,
      serverTimestamp: () => "TS",
    });
    assert.equal(spent.allowed, true);
    assert.equal(spent.spentByServer, true);

    const denied = await consumeOrSpendAiCredit({
      dbInstance: mockDb,
      uid: "u2",
      action: "recipe_web_import",
      resolveAccount: fakeResolve,
      canAccessAccount: async () => true,
      serverTimestamp: () => "TS",
    });
    assert.equal(denied.allowed, false);
    assert.equal(denied.status, 402);
    assert.equal(denied.reason, "insufficient_credits");
  });
});
