const assert = require("node:assert/strict");
const {describe, it} = require("node:test");
const {
  escapeHtml,
  sanitizeHttpsImageUrl,
  computeCookTimeMinutes,
  buildShareCardHtml,
  handleRenderShareCard,
} = require("../src/social");

/**
 * Creates a lightweight in-memory Firestore mock for `rendersharecard`.
 * @param {Object=} initialDocs Map of collection/doc path to data.
 * @return {Object}
 */
function createMockDb(initialDocs = {}) {
  const store = new Map(Object.entries(initialDocs));
  return {
    collection(name) {
      return {
        doc(id) {
          return {
            async get() {
              const key = `${name}/${id}`;
              const exists = store.has(key);
              const val = exists ? store.get(key) : undefined;
              return {
                exists,
                data: () => (val ? {...val} : undefined),
              };
            },
          };
        },
      };
    },
  };
}

/**
 * Creates a mock Express-like HTTP response.
 * @return {Object}
 */
function createMockRes() {
  const res = {
    statusCode: 200,
    headers: {},
    body: "",
    setHeader(name, value) {
      res.headers[String(name).toLowerCase()] = value;
    },
    status(code) {
      res.statusCode = code;
      return res;
    },
    send(payload) {
      res.body = payload;
      return res;
    },
  };
  return res;
}

describe("Share Card HTML Generator", () => {
  it("escapes XSS payloads in titles, descriptions, and tweaks", () => {
    const escaped = escapeHtml("<script>alert(\"xss\")</script> & 'quote'");
    assert.equal(escaped.includes("<script>"), false);
    assert.equal(escaped.includes("&lt;script&gt;"), true);

    const html = buildShareCardHtml({
      type: "recipe",
      id: "r1",
      title: "Pasta <script>alert(1)</script>",
      description: "Best <b>dish</b> \"ever\"",
      imageUrl: "javascript:alert(1)",
      ingredientsPreview: ["<img src=x onerror=alert(1)> Garlic"],
    });
    assert.equal(html.includes("<script>"), false);
    assert.equal(html.includes("javascript:alert"), false);
    assert.equal(html.includes("<img"), false);
    assert.equal(html.includes("https://slera.web.app/recipe/r1"), true);
  });

  it("renders rich public recipe card with servings, steps, and ingredient preview", () => {
    const html = buildShareCardHtml({
      type: "recipe",
      id: "rec_123",
      title: "Nasi Goreng Kampung",
      description: "Smoky Indonesian fried rice ready in 15 minutes.",
      imageUrl: "https://firebasestorage.googleapis.com/v0/b/sleraapp/o/nasi.jpg",
      authorName: "Slera Kitchen",
      servings: 2,
      stepCount: 4,
      ingredientsPreview: ["2 plate cooked rice", "3 cloves garlic"],
    });
    assert.equal(html.includes("Nasi Goreng Kampung"), true);
    assert.equal(html.includes("2 servings"), true);
    assert.equal(html.includes("4 steps"), true);
    assert.equal(html.includes("2 plate cooked rice"), true);
    assert.equal(html.includes("Open in Slera"), true);
    assert.equal(html.includes("https://slera.web.app/recipe/rec_123"), true);
  });

  it("renders public Post card with star rating, linked recipe, and tweak note", () => {
    const html = buildShareCardHtml({
      type: "post",
      id: "post_1",
      title: "Tuscan Chicken — Post by Chef Maya",
      description: "Turned out super creamy!",
      imageUrl: "https://firebasestorage.googleapis.com/v0/b/sleraapp/o/post.jpg",
      authorName: "Chef Maya",
      rating: 5,
      tweakNote: "Added spinach and chili flakes",
      recipeTitle: "Tuscan Chicken",
      recipeId: "rec_tuscan",
    });
    assert.equal(html.includes("★ 5/5"), true);
    assert.equal(html.includes("Added spinach and chili flakes"), true);
    assert.equal(html.includes("Cooked: Tuscan Chicken"), true);
    assert.equal(html.includes("https://slera.web.app/recipe/rec_tuscan"), true);
  });

  it("supports standalone post share cards without linked recipe", () => {
    const html = buildShareCardHtml({
      type: "post",
      id: "post_2",
      title: "Anyone have a great smash burger recipe?",
      description: "Looking for crispy lacy edges.",
      authorName: "Chef Maya",
    });
    assert.equal(html.includes("★"), false);
    assert.equal(html.includes("Cooked:"), false);
    assert.equal(html.includes("Anyone have a great smash burger recipe?"), true);
  });

  it("enriches public post and plate share cards when linked recipe has visibility === 'public'", async () => {
    const mockDb = createMockDb({
      "posts/post_pub": {
        visibility: "public",
        authorName: "Chef Maya",
        recipeId: "rec_pub",
        recipeTitle: "Crispy Garlic Noodles",
        caption: "Weeknight staple!",
        rating: 5,
        tweakNote: "Extra chili crisp",
        photoUrls: ["https://firebasestorage.googleapis.com/v0/b/sleraapp/o/noodles.jpg"],
      },
      "recipes/rec_pub": {
        visibility: "public",
        title: "Crispy Garlic Noodles",
        servings: 4,
        steps: [
          {instruction: "Boil noodles", timers: [360]},
          {instruction: "Saute garlic", timers: [180, 120]},
          {instruction: "Toss with sauce", timers: []},
        ],
        ingredients: [
          {name: "wheat noodles", quantity: 400, unit: "g"},
          {name: "garlic", quantity: 6, unit: "cloves"},
          {name: "soy sauce", quantity: 2, unit: "tbsp"},
        ],
      },
    });

    for (const type of ["post", "plate"]) {
      const res = createMockRes();
      await handleRenderShareCard(
          {query: {id: "post_pub", type}},
          res,
          {db: mockDb},
      );
      assert.equal(res.statusCode, 200);
      assert.equal(res.body.includes("★ 5/5"), true);
      assert.equal(res.body.includes("11 min"), true);
      assert.equal(res.body.includes("4 servings"), true);
      assert.equal(res.body.includes("3 steps"), true);
      assert.equal(res.body.includes("400 g wheat noodles"), true);
      assert.equal(res.body.includes("6 cloves garlic"), true);
      assert.equal(res.body.includes("Extra chili crisp"), true);
      assert.equal(res.body.includes("https://slera.web.app/recipe/rec_pub"), true);
    }

    assert.equal(computeCookTimeMinutes({prepTimeMinutes: 10, cookTimeMinutes: 15}), 25);
  });

  it("strictly prevents draft, private, and unlisted recipe leaks onto post/plate share cards", async () => {
    for (const hiddenVisibility of ["draft", "private", "unlisted"]) {
      const mockDb = createMockDb({
        "posts/post_hidden": {
          visibility: "public",
          authorName: "Chef Ari",
          recipeId: "rec_secret",
          recipeTitle: "My Cook",
          caption: "Dinner tonight",
          photoUrl: "https://firebasestorage.googleapis.com/v0/b/sleraapp/o/plate.jpg",
        },
        "recipes/rec_secret": {
          visibility: hiddenVisibility,
          title: "SECRET_DRAFT_TITLE",
          servings: 9,
          prepTimeMinutes: 42,
          steps: [{instruction: "Secret step", timers: [600]}],
          ingredients: [{name: "SECRET_TRUFFLE_INGREDIENT", quantity: 1, unit: "oz"}],
        },
      });

      const res = createMockRes();
      await handleRenderShareCard(
          {query: {id: "post_hidden", type: "plate"}},
          res,
          {db: mockDb},
      );
      assert.equal(res.statusCode, 200);
      assert.equal(res.body.includes("Dinner tonight"), true);
      assert.equal(res.body.includes("9 servings"), false);
      assert.equal(res.body.includes("1 steps"), false);
      assert.equal(res.body.includes("42 min"), false);
      assert.equal(res.body.includes("SECRET_TRUFFLE_INGREDIENT"), false);
      assert.equal(res.body.includes("SECRET_DRAFT_TITLE"), false);
    }
  });

  it("falls back gracefully when linked recipe doc is missing", async () => {
    const mockDb = createMockDb({
      "posts/post_missing_rec": {
        visibility: "public",
        authorName: "Chef Leo",
        recipeId: "rec_deleted",
        recipeTitle: "Roasted Carrots",
        caption: "Sweet and caramelized!",
        rating: 4,
      },
    });

    const res = createMockRes();
    await handleRenderShareCard(
        {query: {id: "post_missing_rec", type: "post"}},
        res,
        {db: mockDb},
    );
    assert.equal(res.statusCode, 200);
    assert.equal(res.body.includes("Roasted Carrots — Post by Chef Leo"), true);
    assert.equal(res.body.includes("Sweet and caramelized!"), true);
    assert.equal(res.body.includes("★ 4/5"), true);
    assert.equal(res.body.includes("servings"), false);
    assert.equal(res.body.includes("Ingredients preview"), false);
  });

  it("sanitizes XSS vectors and rejects non-HTTPS or quote-breaking URLs across all enriched fields", async () => {
    assert.equal(sanitizeHttpsImageUrl("http://evil.com/x.jpg"), "");
    assert.equal(sanitizeHttpsImageUrl("javascript:alert(1)"), "");
    assert.equal(sanitizeHttpsImageUrl("https://cdn.example.com/a.jpg\nSet-Cookie: x=1"), "");
    assert.equal(sanitizeHttpsImageUrl("https://cdn.example.com/pic.jpg\" onerror=\"alert(6)"), "");

    const mockDb = createMockDb({
      "posts/post_xss": {
        visibility: "public",
        authorName: "Chef <script>alert(1)</script>",
        recipeId: "rec_xss\" onclick=\"alert(2)",
        recipeTitle: "<svg onload=alert(3)>",
        caption: "Caption <img src=x onerror=alert(4)>",
        tweakNote: "Tweak <iframe src=https://evil.test/x>",
        photoUrl: "javascript:alert(5)",
      },
      "recipes/rec_xss\" onclick=\"alert(2)": {
        visibility: "public",
        servings: 2,
        cookTimeMinutes: 15,
        steps: [{instruction: "Cook"}],
        ingredients: [
          {name: "<script>steal()</script> Salt", quantity: 1, unit: "<b onclick=x>tsp</b>"},
        ],
      },
    });

    const res = createMockRes();
    await handleRenderShareCard(
        {query: {id: "post_xss", type: "post"}},
        res,
        {db: mockDb},
    );
    assert.equal(res.statusCode, 200);
    assert.equal(res.body.includes("<script>"), false);
    assert.equal(res.body.includes("<svg"), false);
    assert.equal(res.body.includes("<iframe"), false);
    assert.equal(res.body.includes("<img"), false);
    assert.equal(res.body.includes("javascript:"), false);
    assert.equal(res.body.includes("&lt;iframe src=https://evil.test/x&gt;"), true);
    assert.equal(res.body.includes("&lt;img src=x onerror=alert(4)&gt;"), true);
    assert.equal(res.body.includes("&lt;script&gt;steal()&lt;/script&gt;"), true);
    assert.equal(res.body.includes("&lt;b onclick=x&gt;tsp&lt;/b&gt;"), true);
    assert.equal(res.body.includes("https://slera.web.app/recipe/rec_xss%22%20onclick%3D%22alert(2)"), true);
  });

  it("does not leak unapproved or flagged Bite details on public share cards", async () => {
    const mockDb = createMockDb({
      "video_posts/bite_pending": {
        status: "pending_review",
        caption: "SECRET PENDING CAPTION",
        creatorName: "Hidden Creator",
        thumbnail: "https://example.com/pending.jpg",
      },
      "video_posts/bite_approved": {
        status: "approved",
        caption: "Approved Bite Caption",
        creatorName: "Chef Ayu",
        thumbnail: "https://example.com/approved.jpg",
      },
    });

    const pendingRes = createMockRes();
    await handleRenderShareCard(
        {query: {id: "bite_pending", type: "bite"}},
        pendingRes,
        {db: mockDb},
    );
    assert.equal(pendingRes.body.includes("SECRET PENDING CAPTION"), false);
    assert.equal(pendingRes.body.includes("Hidden Creator"), false);

    const approvedRes = createMockRes();
    await handleRenderShareCard(
        {query: {id: "bite_approved", type: "bite"}},
        approvedRes,
        {db: mockDb},
    );
    assert.equal(approvedRes.body.includes("Approved Bite Caption"), true);
    assert.equal(approvedRes.body.includes("Chef Ayu"), true);
  });
});
