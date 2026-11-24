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
 * Accepts only bounded HTTPS image URLs for OpenGraph share previews.
 * @param {string} rawUrl Candidate image URL.
 * @return {string} Sanitized HTTPS URL or empty string.
 */
function sanitizeHttpsImageUrl(rawUrl) {
  const clean = safeString(rawUrl, 1000);
  return /^https:\/\//i.test(clean) ? clean : "";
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
    `https://slera.app/recipe/${encodeURIComponent(targetRecipeId)}` :
    "https://slera.app";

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
    pills.push(`★ ${Number(rating).toFixed(0)}/5`);
  }
  if (Number.isFinite(Number(servings)) && Number(servings) > 0) {
    pills.push(`${Number(servings)} servings`);
  }
  if (Number.isFinite(Number(stepCount)) && Number(stepCount) > 0) {
    pills.push(`${Number(stepCount)} steps`);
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
    ingredientsPreview.map((item) => escapeHtml(item)).filter(Boolean).slice(0, 6) :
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
${pillsHtml}${tweakHtml}${ingredientsHtml}    <a class="cta" href="${escapeHtml(deepLinkUrl)}">Open in Slera</a>
    <div class="stores">
      <a href="https://play.google.com/store/apps/details?id=app.slera">Google Play</a>
      <a href="https://slera.app">App Store</a>
    </div>
  </main>
</body>
</html>`;
}

const rendersharecard = onRequest(
    {
      cors: true,
      region: "us-central1",
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      const id = safeString(req.query.id || (req.body && req.body.id), 180);
      const type = safeString(req.query.type || (req.body && req.body.type), 30) || "recipe";

      if (!id) {
        return res.status(400).send("Missing item ID.");
      }

      let title = "Slera Cooking";
      let description = "AI-powered cooking companion and social recipe kitchen.";
      let imageUrl = "";
      let authorName = "";
      let servings = null;
      let stepCount = null;
      let ingredientsPreview = [];
      let rating = null;
      let tweakNote = "";
      let recipeTitle = "";
      let recipeId = "";

      try {
        if (type === "post" || type === "plate") {
          const doc = await db.collection("posts").doc(id).get();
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
        } else if (type === "bite") {
          const doc = await db.collection("video_posts").doc(id).get();
          if (doc.exists) {
            const data = doc.data() || {};
            title = safeString(data.caption, 100) || `Bite by ${safeString(data.creatorName, 50) || "Chef"}`;
            authorName = safeString(data.creatorName, 60);
            description = `Watch cooking bite by ${authorName || "Chef"} on Slera!`;
            imageUrl = sanitizeHttpsImageUrl(data.thumbnail || data.creatorAvatar);
          }
        } else {
          const doc = await db.collection("recipes").doc(id).get();
          if (doc.exists) {
            const data = doc.data() || {};
            if (data.visibility !== "private") {
              title = safeString(data.title, 120) || "Recipe on Slera";
              description = safeString(data.description, 300) ||
                "Check out this recipe and pantry checklist on Slera.";
              const rawImage = data.mainImageUrl ||
                (Array.isArray(data.imageUrls) ? data.imageUrls[0] : null);
              imageUrl = sanitizeHttpsImageUrl(rawImage);
              authorName = safeString(data.authorName || data.sourceAuthor, 80);
              servings = Number(data.servings) || null;
              stepCount = Array.isArray(data.steps) ? data.steps.length : null;
              recipeId = id;
              if (Array.isArray(data.ingredients)) {
                ingredientsPreview = data.ingredients
                    .slice(0, 6)
                    .map((ing) => {
                      if (!ing || typeof ing !== "object") return "";
                      const qty = Number(ing.quantity) > 0 ? `${ing.quantity} ` : "";
                      const unit = ing.unit ? `${safeString(ing.unit, 20)} ` : "";
                      const name = safeString(ing.name, 80);
                      return `${qty}${unit}${name}`.trim();
                    })
                    .filter(Boolean);
              }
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
        ingredientsPreview,
        rating,
        tweakNote,
        recipeTitle,
        recipeId,
      });

      res.setHeader("Content-Type", "text/html; charset=utf-8");
      res.setHeader("Cache-Control", "public, max-age=300, s-maxage=600");
      return res.status(200).send(html);
    },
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
  onFollowCreated,
  onChatMessageCreated,
  escapeHtml,
  buildShareCardHtml,
};

