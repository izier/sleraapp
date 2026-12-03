const {describe, it, beforeEach} = require("node:test");
const assert = require("node:assert/strict");
const Module = require("node:module");
const path = require("node:path");

/* eslint-disable require-jsdoc */
function createMockDb(initial = {}) {
  const store = new Map(Object.entries(initial));

  function clone(v) {
    return v === undefined ? undefined : JSON.parse(JSON.stringify(v));
  }

  function makeDocRef(docPath) {
    const id = docPath.split("/").pop();
    return {
      id,
      path: docPath,
      async get() {
        const data = store.get(docPath);
        return {
          id,
          exists: data !== undefined,
          data: () => clone(data),
          ref: makeDocRef(docPath),
        };
      },
      async set(data, opts) {
        const prev = opts && opts.merge ? (store.get(docPath) || {}) : {};
        store.set(docPath, {...prev, ...clone(data)});
      },
      async update(data) {
        const prev = store.get(docPath) || {};
        store.set(docPath, {...prev, ...clone(data)});
      },
      async delete() {
        store.delete(docPath);
      },
      collection(sub) {
        return makeCollectionRef(`${docPath}/${sub}`);
      },
    };
  }

  function makeCollectionRef(colPath) {
    const filters = [];
    const query = {
      where(field, op, value) {
        filters.push({field, op, value});
        return query;
      },
      limit() {
        return query;
      },
      async get() {
        const prefix = `${colPath}/`;
        const docs = [];
        for (const [docPath, data] of store.entries()) {
          if (!docPath.startsWith(prefix)) continue;
          const rest = docPath.slice(prefix.length);
          if (rest.includes("/")) continue;
          let match = true;
          for (const f of filters) {
            if (f.op === "array-contains") {
              if (!Array.isArray(data[f.field]) || !data[f.field].includes(f.value)) {
                match = false;
              }
            } else if (f.op === "==") {
              if (data[f.field] !== f.value) {
                match = false;
              }
            }
          }
          if (match) {
            const id = docPath.split("/").pop();
            docs.push({
              id,
              exists: true,
              data: () => clone(data),
              ref: makeDocRef(docPath),
            });
          }
        }
        return {empty: docs.length === 0, size: docs.length, docs};
      },
      doc(id) {
        return makeDocRef(`${colPath}/${id}`);
      },
    };
    return query;
  }

  return {
    store,
    collection(colPath) {
      return makeCollectionRef(colPath);
    },
    batch() {
      const ops = [];
      return {
        set(ref, data, opts) {
          ops.push(() => ref.set(data, opts));
        },
        update(ref, data) {
          ops.push(() => ref.update(data));
        },
        delete(ref) {
          ops.push(() => ref.delete());
        },
        async commit() {
          for (const op of ops) {
            await op();
          }
        },
      };
    },
    async runTransaction(fn) {
      const tx = {
        get(ref) {
          return ref.get();
        },
        getAll(...refs) {
          return Promise.all(refs.map((r) => r.get()));
        },
        set(ref, data, opts) {
          return ref.set(data, opts);
        },
        update(ref, data) {
          return ref.update(data);
        },
        delete(ref) {
          return ref.delete();
        },
      };
      return fn(tx);
    },
  };
}

function loadHouseholdModule(mockDb, callerUid = "alice") {
  const householdPath = require.resolve("../src/household");
  delete require.cache[householdPath];

  const origLoad = Module._load;
  Module._load = function(request, parent, ...rest) {
    if (request === "./config" && parent && parent.filename.endsWith(`${path.sep}src${path.sep}household.js`)) {
      return {
        db: mockDb,
        FieldValue: {
          serverTimestamp: () => "SERVER_TS",
        },
        HOUSEHOLD_REGION: "us-central1",
        safeString: (v, max = 500) => (typeof v === "string" ? v.slice(0, max) : ""),
        entitlementForUserData: () => ({maxAccounts: 2, maxKitchens: 1}),
        verifyServerAuth: async () => ({uid: callerUid}),
        createNotification: async () => {},
        NOTIFICATION_TYPE: {SYSTEM: "system"},
      };
    }
    if (request === "firebase-functions/v2/https") {
      return {
        onRequest: (_opts, handler) => handler,
      };
    }
    return origLoad.apply(this, [request, parent, ...rest]);
  };

  try {
    return require("../src/household");
  } finally {
    Module._load = origLoad;
  }
}

function makeRes() {
  return {
    statusCode: 200,
    body: null,
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(payload) {
      this.body = payload;
      return this;
    },
  };
}
/* eslint-enable require-jsdoc */

describe("household.js prepareaccountdeletion", () => {
  let db;

  beforeEach(() => {
    db = createMockDb({
      // Shared household where alice is non-owner member
      "households/shared_1": {
        ownerId: "bob",
        memberIds: ["bob", "alice"],
        name: "Bob Kitchen",
      },
      "households/shared_1/pantry_lines/egg": {name: "Egg", quantity: 6},
      "shopping_lists/shared_1": {householdId: "shared_1"},
      "shopping_lists/shared_1/items/milk": {name: "Milk"},

      // Shared household where alice IS owner with remaining member charlie
      "households/shared_2": {
        ownerId: "alice",
        memberIds: ["alice", "charlie"],
        name: "Alice & Charlie",
      },
      "households/shared_2/pantry_lines/rice": {name: "Rice", quantity: 2},

      // Private solo household of alice
      "households/private_alice": {
        ownerId: "alice",
        memberIds: ["alice"],
        name: "My Kitchen",
      },
      "households/private_alice/pantry_lines/salt": {name: "Salt", quantity: 1},
      "households/private_alice/pantry_events/ev1": {type: "restock"},
      "shopping_lists/private_alice": {householdId: "private_alice"},
      "shopping_lists/private_alice/items/oil": {name: "Oil"},

      // Immutable client metrics
      "user_metrics/alice": {updatedAt: "2026-12-01"},
      "user_metrics/alice/events/m1": {eventName: "meal_cooked_completed"},
    });
  });

  it("preserves shared pantry/lists on member exit, transfers ownership, deletes solo household and metrics, and writes durable audit", async () => {
    const mod = loadHouseholdModule(db, "alice");
    const res = makeRes();

    await mod.prepareaccountdeletion({method: "POST", body: {}}, res);

    assert.equal(res.statusCode, 200);
    assert.equal(res.body.ok, true);
    assert.deepEqual(res.body.householdsLeft.sort(), ["shared_1", "shared_2"]);
    assert.deepEqual(res.body.householdsTransferred, ["shared_2"]);
    assert.deepEqual(res.body.householdsDeleted, ["private_alice"]);

    // shared_1: alice removed, bob remains owner, pantry & shopping list preserved
    assert.deepEqual(db.store.get("households/shared_1").memberIds, ["bob"]);
    assert.equal(db.store.get("households/shared_1").ownerId, "bob");
    assert.ok(db.store.has("households/shared_1/pantry_lines/egg"));
    assert.ok(db.store.has("shopping_lists/shared_1/items/milk"));

    // shared_2: ownership transferred to charlie, pantry preserved
    assert.deepEqual(db.store.get("households/shared_2").memberIds, ["charlie"]);
    assert.equal(db.store.get("households/shared_2").ownerId, "charlie");
    assert.ok(db.store.has("households/shared_2/pantry_lines/rice"));

    // private_alice: completely deleted
    assert.equal(db.store.has("households/private_alice"), false);
    assert.equal(db.store.has("households/private_alice/pantry_lines/salt"), false);
    assert.equal(db.store.has("households/private_alice/pantry_events/ev1"), false);
    assert.equal(db.store.has("shopping_lists/private_alice"), false);
    assert.equal(db.store.has("shopping_lists/private_alice/items/oil"), false);

    // user_metrics deleted
    assert.equal(db.store.has("user_metrics/alice"), false);
    assert.equal(db.store.has("user_metrics/alice/events/m1"), false);

    // Durable deletion record written
    const record = db.store.get("account_deletion_requests/alice");
    assert.equal(record.status, "completed");
    assert.equal(record.uid, "alice");
  });
});
