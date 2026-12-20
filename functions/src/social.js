const {onRequest} = require("firebase-functions/v2/https");
const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {
  db,
  NOTIFICATION_TYPE,
  safeString,
  createNotification,
} = require("./config");

/**
 * Escapes HTML special characters to prevent XSS in server-rendered cards.
 * @param {string} value Raw input string.
 * @return {string} Escaped HTML-safe string.
 */
function escapeHtml(value) {
  return String(value || "")
      .replace(/&/g, "&amp;")
      .replace(/</g, "&lt;")
      .replace(/>/g, "&gt;")
      .replace(/"/g, "&quot;")
      .replace(/'/g, "&#39;");
}

/**
 * Checks whether a candidate URL contains control characters, whitespace, or
 * quote/angle-bracket characters.
 * @param {string} str Candidate URL string.
 * @return {boolean}
 */
function hasUnsafeUrlChars(str) {
  for (let i = 0; i < str.length; i++) {
    const code = str.charCodeAt(i);
    if (code <= 32 || code === 127) return true;
  }
  return /["'<>]/.test(str);
}

/**
 * Accepts only bounded HTTPS image URLs for OpenGraph share previews.
 * Rejects control characters, non-HTTPS schemes, quotes, and malformed URLs.
 * @param {string} rawUrl Candidate image URL.
 * @return {string} Sanitized HTTPS URL or empty string.
 */
function sanitizeHttpsImageUrl(rawUrl) {
  const clean = safeString(rawUrl, 1000);
  if (!clean || hasUnsafeUrlChars(clean)) return "";
  try {
    const parsed = new URL(clean);
    if (parsed.protocol !== "https:" || !parsed.hostname) {
      return "";
    }
    return parsed.toString();
  } catch (_) {
    return "";
  }
}

/**
 * Computes rounded total cook/prep duration in minutes from explicit minute
 * fields or by summing positive `step.timers` (stored in seconds).
 * @param {Object=} recipeData Recipe document data.
 * @return {number|null}
 */
function computeCookTimeMinutes(recipeData = {}) {
  if (!recipeData || typeof recipeData !== "object") return null;

  const totalExplicit = Number(recipeData.totalTimeMinutes);
  if (Number.isFinite(totalExplicit) && totalExplicit > 0) {
    return Math.round(totalExplicit);
  }

  const prepMins = Number(recipeData.prepTimeMinutes);
  const cookMins = Number(recipeData.cookTimeMinutes);
  const validPrep = Number.isFinite(prepMins) && prepMins > 0 ? prepMins : 0;
  const validCook = Number.isFinite(cookMins) && cookMins > 0 ? cookMins : 0;
  if (validPrep + validCook > 0) {
    return Math.round(validPrep + validCook);
  }

  if (Array.isArray(recipeData.steps)) {
    let totalSeconds = 0;
    for (const step of recipeData.steps) {
      if (!step || !Array.isArray(step.timers)) continue;
      for (const sec of step.timers) {
        const parsed = Number(sec);
        if (Number.isFinite(parsed) && parsed > 0) {
          totalSeconds += parsed;
        }
      }
    }
    if (totalSeconds > 0) {
      return Math.max(1, Math.round(totalSeconds / 60));
    }
  }

  return null;
}

/**
 * Extracts up to 6 concise ingredient strings from a recipe document.
 * @param {Array<Object>=} ingredients Raw recipe ingredients array.
 * @return {Array<string>}
 */
function extractIngredientsPreview(ingredients) {
  if (!Array.isArray(ingredients)) return [];
  return ingredients
      .slice(0, 6)
      .map((ing) => {
        if (!ing || typeof ing !== "object") return "";
        const qtyNum = Number(ing.quantity);
        const qty = Number.isFinite(qtyNum) && qtyNum > 0 ? `${qtyNum} ` : "";
        const unit = ing.unit ? `${safeString(ing.unit, 20)} ` : "";
        const name = safeString(ing.name, 80);
        if (!name) return "";
        return safeString(`${qty}${unit}${name}`, 140);
      })
      .filter(Boolean);
}

/**
 * Builds an HTML share preview and deep-link card for a public recipe, post, or bite.
 * @param {Object} options Card metadata fields.
 * @return {string} Complete HTML document string.
 */
function buildShareCardHtml({
  type = "recipe",
  id = "",
  title = "Slera Cooking",
  description = "AI-powered cooking companion and social recipe kitchen.",
  imageUrl = "",
  authorName = "",
  servings = null,
  stepCount = null,
  cookTimeMinutes = null,
  ingredientsPreview = [],
  rating = null,
  tweakNote = "",
  recipeTitle = "",
  recipeId = "",
}) {
  const safeTitle = escapeHtml(title);
  const safeDesc = escapeHtml(description);
  const safeImage = escapeHtml(sanitizeHttpsImageUrl(imageUrl));
  const safeAuthor = escapeHtml(authorName);
  const safeTweak = escapeHtml(tweakNote);
  const safeRecipeTitle = escapeHtml(recipeTitle);
  const targetRecipeId = safeString(recipeId || (type === "recipe" ? id : ""), 180);
  const deepLinkUrl = targetRecipeId ?
    `https://slera.web.app/recipe/${encodeURIComponent(targetRecipeId)}` :
    "https://slera.web.app";
  const safeDeepLinkUrl = escapeHtml(deepLinkUrl);

  const ogImageMeta = safeImage ?
    `  <meta property="og:image" content="${safeImage}">\n` :
    "";
  const twitterImageMeta = safeImage ?
    `  <meta name="twitter:image" content="${safeImage}">\n` :
    "";
  const bodyImageTag = safeImage ?
    `    <img class="hero" src="${safeImage}" alt="${safeTitle}">\n` :
    "";

  const isPostLike = type === "post" || type === "plate";
  const pills = [];
  if (isPostLike && Number.isFinite(Number(rating)) && Number(rating) > 0) {
    const clampedRating = Math.min(Math.max(Number(rating), 1), 5);
    pills.push(`★ ${clampedRating.toFixed(0)}/5`);
  }
  if (Number.isFinite(Number(cookTimeMinutes)) && Number(cookTimeMinutes) > 0) {
    pills.push(`${Math.round(Number(cookTimeMinutes))} min`);
  }
  if (Number.isFinite(Number(servings)) && Number(servings) > 0) {
    pills.push(`${Math.round(Number(servings))} servings`);
  }
  if (Number.isFinite(Number(stepCount)) && Number(stepCount) > 0) {
    pills.push(`${Math.round(Number(stepCount))} steps`);
  }
  if (safeAuthor) {
    pills.push(`by ${safeAuthor}`);
  }
  const pillsHtml = pills.length > 0 ?
    `    <div class="pills">${pills.map((p) => `<span class="pill">${escapeHtml(p)}</span>`).join("")}</div>\n` :
    "";

  const linkedRecipeHtml = (isPostLike && safeRecipeTitle) ?
    `    <p class="eyebrow">Cooked: ${safeRecipeTitle}</p>\n` :
    "";
  const tweakHtml = (isPostLike && safeTweak) ?
    `    <div class="tweak"><strong>Tweak:</strong> ${safeTweak}</div>\n` :
    "";
  const previewList = Array.isArray(ingredientsPreview) ?
    ingredientsPreview.map((item) => escapeHtml(safeString(item, 140))).filter(Boolean).slice(0, 6) :
    [];
  const ingredientsHtml = previewList.length > 0 ?
    `    <div class="ingredients"><h3>Ingredients preview</h3><ul>${previewList.map((item) => `<li>${item}</li>`).join("")}</ul></div>\n` :
    "";

  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>${safeTitle} | Slera</title>
  <meta property="og:site_name" content="Slera">
  <meta property="og:title" content="${safeTitle}">
  <meta property="og:description" content="${safeDesc}">
  <meta property="og:url" content="${safeDeepLinkUrl}">
${ogImageMeta}  <meta property="og:type" content="article">
  <meta name="twitter:card" content="${safeImage ? "summary_large_image" : "summary"}">
  <meta name="twitter:title" content="${safeTitle}">
  <meta name="twitter:description" content="${safeDesc}">
${twitterImageMeta}  <style>
    body { margin: 0; font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif; background: #FAF7F2; color: #1F1A17; padding: 20px; }
    .card { max-width: 520px; margin: 0 auto; background: #FFFFFF; border-radius: 20px; padding: 20px; box-shadow: 0 10px 30px rgba(31, 26, 23, 0.08); }
    .brand { font-weight: 800; font-size: 13px; letter-spacing: 0.08em; text-transform: uppercase; color: #D9531E; margin-bottom: 12px; }
    .hero { width: 100%; max-height: 320px; object-fit: cover; border-radius: 14px; margin-bottom: 14px; }
    .eyebrow { margin: 0 0 6px; font-size: 13px; font-weight: 600; color: #D9531E; }
    h1 { margin: 0 0 8px; font-size: 24px; line-height: 1.25; }
    .desc { margin: 0 0 14px; font-size: 15px; line-height: 1.5; color: #5C534E; }
    .pills { display: flex; flex-wrap: wrap; gap: 8px; margin-bottom: 14px; }
    .pill { background: #F5EFE6; color: #3D3530; border-radius: 999px; padding: 5px 11px; font-size: 12px; font-weight: 600; }
    .tweak { background: #FFF3ED; border: 1px solid #F6C5AE; color: #9A3412; border-radius: 12px; padding: 10px 12px; font-size: 14px; margin-bottom: 14px; }
    .ingredients { background: #FAF7F2; border-radius: 12px; padding: 12px 14px; margin-bottom: 16px; }
    .ingredients h3 { margin: 0 0 8px; font-size: 14px; }
    .ingredients ul { margin: 0; padding-left: 18px; color: #3D3530; font-size: 14px; line-height: 1.5; }
    .cta { display: block; text-align: center; background: #D9531E; color: #FFFFFF; text-decoration: none; font-weight: 700; padding: 13px 16px; border-radius: 12px; margin-bottom: 12px; }
    .stores { display: flex; justify-content: center; gap: 16px; font-size: 13px; }
    .stores a { color: #5C534E; text-decoration: underline; }
  </style>
</head>
<body>
  <main class="card">
    <div class="brand">Slera</div>
${bodyImageTag}${linkedRecipeHtml}    <h1>${safeTitle}</h1>
    <p class="desc">${safeDesc}</p>
${pillsHtml}${tweakHtml}${ingredientsHtml}    <a class="cta" href="${safeDeepLinkUrl}">Open in Slera</a>
    <div class="stores">
      <a href="https://play.google.com/store/apps/details?id=app.slera">Google Play</a>
      <a href="https://slera.web.app">App Store</a>
    </div>
  </main>
</body>
</html>`;
}

/**
 * Core HTTP handler for `rendersharecard` with injectable Firestore instance
 * for deterministic offline testing.
 * @param {Object} req HTTP request.
 * @param {Object} res HTTP response.
 * @param {Object=} deps Optional dependencies (`db`).
 * @return {Promise<*>}
 */
async function handleRenderShareCard(req, res, deps = {}) {
  const dbInstance = deps.db || db;
  const query = req.query || {};
  const body = req.body || {};
  const id = safeString(query.id || body.id, 180);
  const type = safeString(query.type || body.type, 30) || "recipe";

  if (!id) {
    return res.status(400).send("Missing item ID.");
  }

  let title = "Slera Cooking";
  let description = "AI-powered cooking companion and social recipe kitchen.";
  let imageUrl = "";
  let authorName = "";
  let servings = null;
  let stepCount = null;
  let cookTimeMinutes = null;
  let ingredientsPreview = [];
  let rating = null;
  let tweakNote = "";
  let recipeTitle = "";
  let recipeId = "";

  try {
    if (type === "post" || type === "plate") {
      const doc = await dbInstance.collection("posts").doc(id).get();
      const data = doc.exists ? (doc.data() || {}) : null;
      if (!data || data.visibility !== "public") {
        return res.status(404).send("Post not found.");
      }
      recipeTitle = safeString(data.recipeTitle, 140);
      recipeId = safeString(data.recipeId, 128);
      authorName = safeString(data.authorName, 80);
      const captionPreview = safeString(data.caption, 120);
      title = recipeTitle ?
        `${recipeTitle} — Post by ${authorName || "Chef"}` :
        (captionPreview || `Post by ${authorName || "Chef"}` || "Slera Post");
      description = safeString(data.caption, 300) ||
        "Fresh from a home kitchen on Slera.";
      const firstPhoto = Array.isArray(data.photoUrls) ?
        data.photoUrls[0] :
        null;
      imageUrl = sanitizeHttpsImageUrl(firstPhoto || data.photoUrl);
      rating = Number(data.rating) || null;
      tweakNote = safeString(data.tweakNote, 300);

      if (recipeId) {
        try {
          const recipeDoc = await dbInstance
              .collection("recipes")
              .doc(recipeId)
              .get();
          if (recipeDoc.exists) {
            const recipeData = recipeDoc.data() || {};
            // Strictly require visibility === "public" so "draft", "private",
            // and "unlisted" recipes never leak onto public share cards.
            if (recipeData.visibility === "public") {
              if (!recipeTitle) {
                recipeTitle = safeString(recipeData.title, 140);
              }
              const parsedServings = Number(recipeData.servings);
              servings = Number.isFinite(parsedServings) && parsedServings > 0 ?
                Math.round(parsedServings) :
                null;
              stepCount = Array.isArray(recipeData.steps) && recipeData.steps.length > 0 ?
                recipeData.steps.length :
                null;
              cookTimeMinutes = computeCookTimeMinutes(recipeData);
              ingredientsPreview = extractIngredientsPreview(recipeData.ingredients);
              if (!imageUrl) {
                const fallbackRecipeImage = recipeData.mainImageUrl ||
                  (Array.isArray(recipeData.imageUrls) ? recipeData.imageUrls[0] : null);
                imageUrl = sanitizeHttpsImageUrl(fallbackRecipeImage);
              }
            }
          }
        } catch (_) {
          // Graceful fallback: still render the public post card without recipe enrichment.
        }
      }
    } else if (type === "bite") {
      const doc = await dbInstance.collection("video_posts").doc(id).get();
      if (doc.exists) {
        const data = doc.data() || {};
        if (data.status === "approved") {
          title = safeString(data.caption, 100) || `Bite by ${safeString(data.creatorName, 50) || "Chef"}`;
          authorName = safeString(data.creatorName, 60);
          description = `Watch cooking bite by ${authorName || "Chef"} on Slera!`;
          imageUrl = sanitizeHttpsImageUrl(data.thumbnail || data.creatorAvatar);
        }
      }
    } else {
      const doc = await dbInstance.collection("recipes").doc(id).get();
      if (doc.exists) {
        const data = doc.data() || {};
        if (data.visibility === "public") {
          title = safeString(data.title, 120) || "Recipe on Slera";
          description = safeString(data.description, 300) ||
            "Check out this recipe and pantry checklist on Slera.";
          const rawImage = data.mainImageUrl ||
            (Array.isArray(data.imageUrls) ? data.imageUrls[0] : null);
          imageUrl = sanitizeHttpsImageUrl(rawImage);
          authorName = safeString(data.authorName || data.sourceAuthor, 80);
          const parsedServings = Number(data.servings);
          servings = Number.isFinite(parsedServings) && parsedServings > 0 ?
            Math.round(parsedServings) :
            null;
          stepCount = Array.isArray(data.steps) && data.steps.length > 0 ?
            data.steps.length :
            null;
          cookTimeMinutes = computeCookTimeMinutes(data);
          recipeId = id;
          ingredientsPreview = extractIngredientsPreview(data.ingredients);
        }
      }
    }
  } catch (_) {
    // Fallback to defaults on error
  }

  const html = buildShareCardHtml({
    type,
    id,
    title,
    description,
    imageUrl,
    authorName,
    servings,
    stepCount,
    cookTimeMinutes,
    ingredientsPreview,
    rating,
    tweakNote,
    recipeTitle,
    recipeId,
  });

  res.setHeader("Content-Type", "text/html; charset=utf-8");
  res.setHeader("Cache-Control", "public, max-age=300, s-maxage=600");
  return res.status(200).send(html);
}

const rendersharecard = onRequest(
    {
      cors: true,
      region: "us-central1",
      concurrency: 80,
      maxInstances: 20,
    },
    (req, res) => handleRenderShareCard(req, res),
);

const onFollowCreated = onDocumentCreated(
    "follows/{followId}",
    async (event) => {
      const data = event.data && event.data.data();
      if (!data) return;

      const followerId = safeString(data.followerId, 128);
      const followingId = safeString(data.followingId, 128);
      if (!followerId || !followingId || followerId === followingId) return;

      const followerDoc = await db
          .collection("users_public")
          .doc(followerId)
          .get();
      const follower = followerDoc.data() || {};
      const followerName =
        safeString(follower.displayName, 80) ||
        safeString(follower.username, 50) ||
        "Someone";
      const followerAvatarUrl = safeString(follower.avatarUrl, 1000);

      await createNotification({
        userId: followingId,
        title: "New Follower!",
        body: `${followerName} started following you.`,
        type: NOTIFICATION_TYPE.SYSTEM,
        metadata: {
          userId: followerId,
          followerId,
          actorId: followerId,
          actorName: followerName,
          avatarUrl: followerAvatarUrl,
        },
      });
    },
);

const onChatMessageCreated = onDocumentCreated(
    "chat_rooms/{roomId}/messages/{messageId}",
    async (event) => {
      const data = event.data && event.data.data();
      if (!data) return;

      const {roomId, messageId} = event.params;
      const senderId = safeString(data.senderId, 128);
      if (!senderId) return;

      const [roomDoc, senderDoc] = await Promise.all([
        db.collection("chat_rooms").doc(roomId).get(),
        db.collection("users_public").doc(senderId).get(),
      ]);
      const room = roomDoc.data() || {};
      const participants = Array.isArray(room.participantIds) ?
        room.participantIds.map((id) => safeString(id, 128)) :
        [];

      const recipients = participants.filter((id) => id && id !== senderId);
      if (recipients.length === 0) return;
      const sender = senderDoc.data() || {};
      const senderName =
        safeString(sender.displayName, 80) ||
        safeString(sender.username, 50) ||
        "Someone";
      const senderAvatarUrl = safeString(sender.avatarUrl, 1000);

      const body = safeString(data.text, 500) ||
        (data.type === "image" ? "Photo" : "New message");

      await Promise.all(
          recipients.map((recipientId) => createNotification({
            userId: recipientId,
            title: `New message from ${senderName}`,
            body,
            type: NOTIFICATION_TYPE.CHAT,
            metadata: {
              roomId,
              messageId,
              senderId,
              senderName,
              otherParticipantId: senderId,
              avatarUrl: senderAvatarUrl,
            },
          })),
      );
    },
);

module.exports = {
  rendersharecard,
  handleRenderShareCard,
  onFollowCreated,
  onChatMessageCreated,
  escapeHtml,
  sanitizeHttpsImageUrl,
  computeCookTimeMinutes,
  extractIngredientsPreview,
  buildShareCardHtml,
};

