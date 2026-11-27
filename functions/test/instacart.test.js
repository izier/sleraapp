const assert = require("node:assert/strict");
const crypto = require("node:crypto");
const {describe, it} = require("node:test");
const {verifyServerAuth} = require("../src/config");
const {
  handleCreateInstacartRecipeLink,
  validateInstacartPayload,
  buildTrackedInstacartUrl,
  HOURLY_RATE_LIMIT,
  DAILY_RATE_LIMIT,
  MAX_ITEMS,
} = require("../src/instacart");

/**
 * Creates a minimal in-memory Firestore mock supporting doc(), collection(), and runTransaction().
 * @param {Object=} initialDocs Map of document path to initial data.
 * @return {Object}
 */
function createMockFirestore(initialDocs = {}) {
  const store = new Map(Object.entries(initialDocs));

  /**
   * Builds a mock DocumentReference.
   * @param {string} path Document path.
   * @return {Object}
   */
  function makeRef(path) {
    return {
      path,
      id: path.split("/").pop(),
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

/**
 * Creates a mock Express-like HTTP request.
 * @param {Object=} overrides Request field overrides.
 * @return {Object}
 */
function createMockReq(overrides = {}) {
  const headers = {};
  if (overrides.headers) {
    for (const [k, v] of Object.entries(overrides.headers)) {
      headers[k.toLowerCase()] = v;
    }
  }
  return {
    method: "POST",
    body: {},
    query: {},
    ...overrides,
    get(name) {
      return headers[String(name || "").toLowerCase()] || "";
    },
  };
}

/**
 * Creates a mock Express-like HTTP response capturing status, headers, and body.
 * @return {Object}
 */
function createMockRes() {
  const res = {
    statusCode: 200,
    headers: {},
    body: null,
    setHeader(name, value) {
      res.headers[String(name).toLowerCase()] = value;
    },
    set(name, value) {
      res.headers[String(name).toLowerCase()] = value;
    },
    status(code) {
      res.statusCode = code;
      return res;
    },
    json(payload) {
      res.body = payload;
      return res;
    },
    send(payload) {
      res.body = payload;
      return res;
    },
  };
  return res;
}

describe("Instacart IDP Multi-Item Proxy (createinstacartrecipelink)", () => {
  it("rejects non-POST methods with 405 and responds 204 to OPTIONS", async () => {
    const getRes = createMockRes();
    await handleCreateInstacartRecipeLink(
        createMockReq({method: "GET"}),
        getRes,
        {verifyAuth: async () => ({uid: "u1"})},
    );
    assert.equal(getRes.statusCode, 405);
    assert.equal(getRes.body.error, "method-not-allowed");

    const optRes = createMockRes();
    await handleCreateInstacartRecipeLink(
        createMockReq({method: "OPTIONS"}),
        optRes,
    );
    assert.equal(optRes.statusCode, 204);
  });

  it("rejects unauthenticated or missing App Check requests with 401/403 without hitting Firestore or fetch", async () => {
    let fetchCalled = false;
    let txCalled = false;
    const mockDb = {
      collection: () => ({doc: () => ({})}),
      runTransaction: async () => {
        txCalled = true;
      },
    };

    // Real verifyServerAuth rejects missing Authorization header
    const prevEmu = process.env.FUNCTIONS_EMULATOR;
    delete process.env.FUNCTIONS_EMULATOR;
    try {
      const unauthUser = await verifyServerAuth(createMockReq(), true);
      assert.equal(unauthUser, null);
    } finally {
      if (prevEmu !== undefined) process.env.FUNCTIONS_EMULATOR = prevEmu;
    }

    const res401 = createMockRes();
    await handleCreateInstacartRecipeLink(
        createMockReq({body: {items: [{name: "Eggs"}]}}),
        res401,
        {
          db: mockDb,
          verifyAuth: async () => null,
          fetchImpl: async () => {
            fetchCalled = true;
            return {};
          },
        },
    );
    assert.equal(res401.statusCode, 401);
    assert.equal(res401.body.ok, false);
    assert.equal(res401.body.error, "unauthenticated");
    assert.equal(txCalled, false);
    assert.equal(fetchCalled, false);

    const res403 = createMockRes();
    await handleCreateInstacartRecipeLink(
        createMockReq({body: {items: [{name: "Eggs"}]}}),
        res403,
        {
          db: mockDb,
          verifyAuth: async () => ({errorStatus: 403}),
          fetchImpl: async () => {
            fetchCalled = true;
            return {};
          },
        },
    );
    assert.equal(res403.statusCode, 403);
    assert.equal(res403.body.ok, false);
    assert.equal(res403.body.error, "forbidden");
    assert.equal(txCalled, false);
    assert.equal(fetchCalled, false);
  });

  it("returns deterministic 503 idp_not_configured when INSTACART_IDP_API_KEY is unset", async () => {
    const mockDb = createMockFirestore();
    let fetchCalled = false;
    const res = createMockRes();

    await handleCreateInstacartRecipeLink(
        createMockReq({body: {items: [{name: "Milk", quantity: 1, unit: "gallon"}]}}),
        res,
        {
          db: mockDb,
          env: {INSTACART_IDP_API_KEY: "", IMPACT_PARTNER_ID: "partner_1"},
          verifyAuth: async () => ({uid: "uid_1"}),
          fetchImpl: async () => {
            fetchCalled = true;
            return {};
          },
        },
    );

    assert.equal(res.statusCode, 503);
    assert.deepEqual(res.body, {
      ok: false,
      code: "idp_not_configured",
      fallbackMode: "search_url",
    });
    assert.equal(fetchCalled, false);
    assert.equal(mockDb.store.size, 0);
  });

  it("validates and sanitizes items, quantities, units, and partner linkback URLs", async () => {
    const emptyItems = validateInstacartPayload({items: []});
    assert.equal(emptyItems.ok, false);
    assert.equal(emptyItems.error, "items_required");

    const tooMany = validateInstacartPayload({
      items: Array.from({length: MAX_ITEMS + 1}, (_, i) => ({name: `Item ${i}`})),
    });
    assert.equal(tooMany.ok, false);
    assert.equal(tooMany.error, "too_many_items");

    const controlOnlyName = validateInstacartPayload({
      items: [{name: "\u0000\u0007   \n"}],
    });
    assert.equal(controlOnlyName.ok, false);
    assert.equal(controlOnlyName.error, "invalid_item_name");

    const sanitized = validateInstacartPayload({
      title: "  Weeknight\nPasta\u0007  ",
      region: " ca ",
      partnerLinkbackUrl: "https://evil.example.com/phish",
      items: [
        {name: "  Garlic\u0000  Cloves  ", quantity: 3, unit: "cloves"},
        {name: "Olive Oil", quantity: -2, unit: ""},
      ],
    });
    assert.equal(sanitized.ok, true);
    assert.equal(sanitized.value.title, "Weeknight Pasta");
    assert.equal(sanitized.value.region, "CA");
    assert.equal(sanitized.value.partnerLinkbackUrl, "https://slera.app");
    assert.deepEqual(sanitized.value.lineItems, [
      {name: "Garlic Cloves", quantity: 3, unit: "cloves"},
      {name: "Olive Oil", quantity: 1, unit: "each"},
    ]);

    const res400 = createMockRes();
    await handleCreateInstacartRecipeLink(
        createMockReq({body: {items: [{name: ""}]}}),
        res400,
        {
          db: createMockFirestore(),
          env: {INSTACART_IDP_API_KEY: "test_key"},
          verifyAuth: async () => ({uid: "uid_1"}),
        },
    );
    assert.equal(res400.statusCode, 400);
    assert.equal(res400.body.ok, false);
  });

  it("calls Instacart IDP and appends Impact.com tracking parameters via URLSearchParams", async () => {
    const mockDb = createMockFirestore();
    const capturedCalls = [];
    const res = createMockRes();

    await handleCreateInstacartRecipeLink(
        createMockReq({
          body: {
            title: "Garlic Butter Pasta",
            region: "US",
            items: [
              {name: "Spaghetti", quantity: 1, unit: "lb"},
              {name: "Butter", quantity: 4, unit: "tbsp"},
            ],
          },
        }),
        res,
        {
          db: mockDb,
          env: {
            INSTACART_IDP_API_KEY: "idp_secret_123",
            INSTACART_IDP_BASE_URL: "https://connect.dev.instacart.tools/",
            IMPACT_PARTNER_ID: "impact_partner_42",
            IMPACT_CAMPAIGN_ID: "camp_99",
          },
          verifyAuth: async () => ({uid: "user_abc_123"}),
          nowMs: 1780000000000,
          serverTimestamp: () => "SERVER_TS",
          fetchImpl: async (url, init) => {
            capturedCalls.push({url, init});
            return {
              ok: true,
              status: 200,
              async json() {
                return {
                  products_link_url: "https://www.instacart.com/store/recipes/12345?existing=1",
                };
              },
            };
          },
        },
    );

    assert.equal(res.statusCode, 200);
    assert.equal(res.body.ok, true);
    assert.equal(res.body.itemCount, 2);
    assert.equal(capturedCalls.length, 1);
    assert.equal(
        capturedCalls[0].url,
        "https://connect.dev.instacart.tools/idp/v1/products/recipe",
    );
    assert.equal(capturedCalls[0].init.headers.Authorization, "Bearer idp_secret_123");
    assert.equal(capturedCalls[0].init.headers["Content-Type"], "application/json");

    const sentPayload = JSON.parse(capturedCalls[0].init.body);
    assert.equal(sentPayload.link_type, "recipe");
    assert.equal(sentPayload.partner_linkback_url, "https://slera.app");
    assert.deepEqual(sentPayload.line_items, [
      {name: "Spaghetti", quantity: 1, unit: "lb"},
      {name: "Butter", quantity: 4, unit: "tbsp"},
    ]);

    const tracked = new URL(res.body.url);
    assert.equal(tracked.origin, "https://www.instacart.com");
    assert.equal(tracked.searchParams.get("existing"), "1");
    assert.equal(tracked.searchParams.get("utm_source"), "slera");
    assert.equal(tracked.searchParams.get("utm_medium"), "affiliate");
    assert.equal(tracked.searchParams.get("utm_campaign"), "idp_recipe");
    assert.equal(tracked.searchParams.get("irpid"), "impact_partner_42");
    assert.equal(tracked.searchParams.get("ircid"), "camp_99");
    const expectedSubId1 = crypto
        .createHash("sha256")
        .update("user_abc_123", "utf8")
        .digest("hex")
        .slice(0, 16);
    assert.equal(tracked.searchParams.get("subId1"), expectedSubId1);
    assert.equal(res.body.url.includes("user_abc_123"), false);

    // Omitting optional Impact env vars cleanly omits irpid/ircid
    const noImpactUrl = buildTrackedInstacartUrl({
      productsLinkUrl: "https://www.instacart.com/store/recipes/999",
      uid: "user_abc_123",
    });
    const parsedNoImpact = new URL(noImpactUrl);
    assert.equal(parsedNoImpact.searchParams.has("irpid"), false);
    assert.equal(parsedNoImpact.searchParams.has("ircid"), false);
    assert.equal(parsedNoImpact.searchParams.get("utm_source"), "slera");
  });

  it("enforces 20/hr and 60/day rate limits with 429 and Retry-After header", async () => {
    const startMs = 1780000000000;
    const mockDb = createMockFirestore();
    const env = {INSTACART_IDP_API_KEY: "idp_key"};
    const validReq = () => createMockReq({body: {items: [{name: "Eggs", quantity: 12, unit: "each"}]}});
    const okFetch = async () => ({
      ok: true,
      status: 200,
      json: async () => ({products_link_url: "https://www.instacart.com/store/recipes/1"}),
    });

    // Exhaust 20/hr limit
    for (let i = 0; i < HOURLY_RATE_LIMIT; i++) {
      const res = createMockRes();
      await handleCreateInstacartRecipeLink(validReq(), res, {
        db: mockDb,
        env,
        verifyAuth: async () => ({uid: "uid_rate"}),
        nowMs: startMs + i * 1000,
        serverTimestamp: () => "TS",
        fetchImpl: okFetch,
      });
      assert.equal(res.statusCode, 200);
    }

    // 21st request in same hour -> 429 with Retry-After
    let fetchAfterLimit = false;
    const hourlyBlockedRes = createMockRes();
    await handleCreateInstacartRecipeLink(validReq(), hourlyBlockedRes, {
      db: mockDb,
      env,
      verifyAuth: async () => ({uid: "uid_rate"}),
      nowMs: startMs + 30000,
      serverTimestamp: () => "TS",
      fetchImpl: async () => {
        fetchAfterLimit = true;
        return okFetch();
      },
    });
    assert.equal(hourlyBlockedRes.statusCode, 429);
    assert.equal(hourlyBlockedRes.body.error, "hourly_rate_limit_exceeded");
    assert.equal(hourlyBlockedRes.body.fallbackMode, "search_url");
    assert.equal(fetchAfterLimit, false);
    const hourlyRetryAfter = Number(hourlyBlockedRes.headers["retry-after"]);
    assert.ok(Number.isFinite(hourlyRetryAfter) && hourlyRetryAfter > 0 && hourlyRetryAfter <= 3600);

    // Advance 1 hour + 1 second for two more hours to hit 60/day limit (20 + 20 + 20 = 60)
    for (let hourBlock = 1; hourBlock <= 2; hourBlock++) {
      const blockStart = startMs + hourBlock * (60 * 60 * 1000 + 1000);
      for (let i = 0; i < HOURLY_RATE_LIMIT; i++) {
        const res = createMockRes();
        await handleCreateInstacartRecipeLink(validReq(), res, {
          db: mockDb,
          env,
          verifyAuth: async () => ({uid: "uid_rate"}),
          nowMs: blockStart + i * 1000,
          serverTimestamp: () => "TS",
          fetchImpl: okFetch,
        });
        assert.equal(res.statusCode, 200);
      }
    }

    assert.equal(mockDb.store.get("instacart_rate_limits/uid_rate").dayCount, DAILY_RATE_LIMIT);

    // Next hour within same day -> still blocked by 60/day limit
    const dailyBlockedRes = createMockRes();
    await handleCreateInstacartRecipeLink(validReq(), dailyBlockedRes, {
      db: mockDb,
      env,
      verifyAuth: async () => ({uid: "uid_rate"}),
      nowMs: startMs + 4 * (60 * 60 * 1000),
      serverTimestamp: () => "TS",
      fetchImpl: okFetch,
    });
    assert.equal(dailyBlockedRes.statusCode, 429);
    assert.equal(dailyBlockedRes.body.error, "daily_rate_limit_exceeded");
    const dailyRetryAfter = Number(dailyBlockedRes.headers["retry-after"]);
    assert.ok(Number.isFinite(dailyRetryAfter) && dailyRetryAfter > 3600 && dailyRetryAfter <= 86400);
  });

  it("rejects non-HTTPS or malformed IDP products_link_url responses", async () => {
    for (const badUrl of [
      "http://www.instacart.com/store/recipes/123",
      "javascript:alert(1)",
      "data:text/html,<script>alert(1)</script>",
      "/relative/path",
      "",
    ]) {
      const res = createMockRes();
      await handleCreateInstacartRecipeLink(
          createMockReq({body: {items: [{name: "Tomato", quantity: 2, unit: "each"}]}}),
          res,
          {
            db: createMockFirestore(),
            env: {INSTACART_IDP_API_KEY: "idp_key"},
            verifyAuth: async () => ({uid: "uid_bad_url"}),
            serverTimestamp: () => "TS",
            fetchImpl: async () => ({
              ok: true,
              status: 200,
              json: async () => ({products_link_url: badUrl}),
            }),
          },
      );
      assert.equal(res.statusCode, 502);
      assert.equal(res.body.ok, false);
      assert.equal(res.body.code, "invalid_idp_response");
      assert.equal(res.body.fallbackMode, "search_url");
    }
  });
});
