const {describe, it, beforeEach} = require("node:test");
const assert = require("node:assert/strict");
const Module = require("node:module");
const path = require("node:path");

/* eslint-disable require-jsdoc */
function createMockDb(initial = {}) {
  const store = new Map(Object.entries(initial));
  const deletes = [];
  const sets = [];
  const updates = [];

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
        sets.push({path: docPath, data: clone(data), opts});
        const prev = opts && opts.merge ? (store.get(docPath) || {}) : {};
        store.set(docPath, {...prev, ...clone(data)});
      },
      async update(data) {
        updates.push({path: docPath, data: clone(data)});
        const prev = store.get(docPath) || {};
        store.set(docPath, {...prev, ...clone(data)});
      },
      async delete() {
        deletes.push(docPath);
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
    deletes,
    sets,
    updates,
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

function loadUserModule(mockDb) {
  const configPath = require.resolve("../src/config");
  const userPath = require.resolve("../src/user");
  delete require.cache[configPath];
  delete require.cache[userPath];

  const origLoad = Module._load;
  Module._load = function(request, parent, ...rest) {
    if (request === "./config" && parent && parent.filename.endsWith(`${path.sep}src${path.sep}user.js`)) {
      return {
        db: mockDb,
        FieldValue: {
          serverTimestamp: () => "SERVER_TS",
        },
        USERNAME_LOOKUP_REGION: "us-central1",
        safeString: (v, max = 500) => (typeof v === "string" ? v.slice(0, max) : ""),
        normalizeUsername: (v) => (typeof v === "string" ? v.trim().toLowerCase() : ""),
        validUsername: (v) => /^[a-z0-9_]{3,30}$/.test(v),
        verifyRequestUser: async () => ({uid: "alice"}),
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
    return require("../src/user");
  } finally {
    Module._load = origLoad;
  }
}

function makeRes() {
  const headers = {};
  const res = {
    statusCode: 200,
    body: null,
    set(k, v) {
      headers[k.toLowerCase()] = v;
    },
    getHeader(k) {
      return headers[k.toLowerCase()];
    },
    status(code) {
      this.statusCode = code;
      return this;
    },
    json(payload) {
      this.body = payload;
      return this;
    },
  };
  return res;
}
/* eslint-enable require-jsdoc */

describe("user.js resolveusername security", () => {
  let db;
  let userModule;

  beforeEach(() => {
    db = createMockDb({
      "usernames/alice": {userId: "alice"},
      "users/alice": {email: "alice@example.com"},
    });
    userModule = loadUserModule(db);
  });

  it("returns 410 with Cache-Control: no-store and never discloses email", async () => {
    const res = makeRes();
    await userModule.resolveusername({method: "POST", body: {username: "alice"}}, res);
    assert.equal(res.statusCode, 410);
    assert.equal(res.getHeader("cache-control"), "no-store");
    assert.equal(res.body.error, "username-login-disabled");
    assert.equal(res.body.email, undefined);
  });
});
