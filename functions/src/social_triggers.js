const {
  onDocumentCreated,
  onDocumentDeleted,
  onDocumentWritten,
} = require("firebase-functions/v2/firestore");
const axios = require("axios");
const {GoogleGenerativeAI} = require("@google/generative-ai");
const {runWithModelFallback} = require("./ai_models");
const {
  db,
  FieldValue,
  NOTIFICATION_TYPE,
  geminiApiKey,
  logger,
  safeString,
  createNotification,
} = require("./config");

/**
 * @param {string} recipeId Recipe document id.
 * @return {Promise<void>}
 */
async function updateRecipeRatingAggregate(recipeId) {
  const safeRecipeId = safeString(recipeId, 180);
  if (!safeRecipeId) return;

  const ratings = await db
      .collection("recipe_ratings")
      .where("recipeId", "==", safeRecipeId)
      .select("rating")
      .get();

  let ratingTotal = 0;
  ratings.docs.forEach((doc) => {
    const rating = Number((doc.data() || {}).rating || 0);
    if (Number.isFinite(rating)) {
      ratingTotal += rating;
    }
  });

  const ratingCount = ratings.size;
  const ratingAverage = ratingCount > 0 ? ratingTotal / ratingCount : 0;

  await db.collection("recipes").doc(safeRecipeId).set({
    ratingAverage,
    ratingCount,
    ratingTotal,
  }, {merge: true});
}

const onRecipeRatingWritten = onDocumentWritten(
    "recipe_ratings/{ratingId}",
    async (event) => {
      if (!event.data) return;

      const before = event.data.before.exists ?
        event.data.before.data() :
        null;
      const after = event.data.after.exists ?
        event.data.after.data() :
        null;

      // Early exit if rating and recipeId are identical (prevents redundant aggregations)
      if (
        before &&
        after &&
        before.rating === after.rating &&
        before.recipeId === after.recipeId
      ) {
        return;
      }

      const recipeIds = new Set([
        before && before.recipeId,
        after && after.recipeId,
      ].map((id) => safeString(id, 180)).filter(Boolean));

      await Promise.all(
          Array.from(recipeIds).map(updateRecipeRatingAggregate),
      );
    },
);

// LIKES
const onRecipeLikeCreated = onDocumentCreated("recipes/{recipeId}/likes/{userId}", async (event) => {
  const {recipeId, userId} = event.params;
  const recipeRef = db.collection("recipes").doc(recipeId);

  const [, recipeDoc] = await Promise.all([
    recipeRef.update({
      likesCount: FieldValue.increment(1),
    }),
    recipeRef.get(),
  ]);

  // Notify author
  const recipe = recipeDoc.data() || {};
  const authorId = recipe.authorId;
  const recipeTitle = recipe.title || "your recipe";

  if (authorId && authorId !== userId) {
    const userDoc = await db.collection("users_public").doc(userId).get();
    const user = userDoc.data() || {};
    const userName = user.displayName || user.username || "Someone";
    const avatarUrl = safeString(user.avatarUrl, 1000);

    await createNotification({
      userId: authorId,
      title: "New Like!",
      body: `${userName} liked ${recipeTitle}`,
      type: NOTIFICATION_TYPE.SYSTEM,
      metadata: {
        recipeId,
        userId,
        likerId: userId,
        actorName: userName,
        avatarUrl,
      },
    });
  }
});

const onRecipeLikeDeleted = onDocumentDeleted("recipes/{recipeId}/likes/{userId}", async (event) => {
  const {recipeId} = event.params;
  await db.collection("recipes").doc(recipeId).update({
    likesCount: FieldValue.increment(-1),
  });
});

// SAVES
const onRecipeSaveCreated = onDocumentCreated("users/{userId}/saved_recipes/{recipeId}", async (event) => {
  const {recipeId} = event.params;
  await db.collection("recipes").doc(recipeId).update({
    savesCount: FieldValue.increment(1),
  });
});

const onRecipeSaveDeleted = onDocumentDeleted("users/{userId}/saved_recipes/{recipeId}", async (event) => {
  const {recipeId} = event.params;
  await db.collection("recipes").doc(recipeId).update({
    savesCount: FieldValue.increment(-1),
  });
});

// PLANS
const onRecipePlanCreated = onDocumentCreated("users/{userId}/cooking_plans/{recipeId}", async (event) => {
  const {recipeId} = event.params;
  await db.collection("recipes").doc(recipeId).update({
    plansCount: FieldValue.increment(1),
  });
});

const onRecipePlanDeleted = onDocumentDeleted("users/{userId}/cooking_plans/{recipeId}", async (event) => {
  const {recipeId} = event.params;
  await db.collection("recipes").doc(recipeId).update({
    plansCount: FieldValue.increment(-1),
  });
});

// COMMENTS
const onRecipeCommentCreated = onDocumentCreated("recipes/{recipeId}/comments/{commentId}", async (event) => {
  const {recipeId} = event.params;
  const {userId} = event.data.data();
  const recipeRef = db.collection("recipes").doc(recipeId);

  const [, recipeDoc] = await Promise.all([
    recipeRef.update({
      commentsCount: FieldValue.increment(1),
    }),
    recipeRef.get(),
  ]);

  // Notify author
  const recipe = recipeDoc.data() || {};
  const authorId = recipe.authorId;
  const recipeTitle = recipe.title || "your recipe";

  if (authorId && authorId !== userId) {
    const userDoc = await db.collection("users_public").doc(userId).get();
    const user = userDoc.data() || {};
    const userName = user.displayName || user.username || "Someone";
    const avatarUrl = safeString(user.avatarUrl, 1000);

    await createNotification({
      userId: authorId,
      title: "New Comment!",
      body: `${userName} commented on ${recipeTitle}`,
      type: NOTIFICATION_TYPE.SYSTEM,
      metadata: {
        recipeId,
        commentId: event.params.commentId,
        userId,
        actorName: userName,
        avatarUrl,
      },
    });
  }
});

const onRecipeCommentDeleted = onDocumentDeleted("recipes/{recipeId}/comments/{commentId}", async (event) => {
  const {recipeId} = event.params;
  await db.collection("recipes").doc(recipeId).update({
    commentsCount: FieldValue.increment(-1),
  });
});

// REPLIES
const onRecipeReplyCreated = onDocumentCreated("recipes/{recipeId}/comments/{commentId}/replies/{replyId}", async (event) => {
  const {recipeId, commentId} = event.params;
  const {userId} = event.data.data();
  const commentRef = db.collection("recipes").doc(recipeId).collection("comments").doc(commentId);

  const [, commentDoc] = await Promise.all([
    commentRef.update({
      replyCount: FieldValue.increment(1),
    }),
    commentRef.get(),
  ]);

  // Notify original commenter
  const comment = commentDoc.data() || {};
  const recipientId = comment.userId;

  if (recipientId && recipientId !== userId) {
    const userDoc = await db.collection("users_public").doc(userId).get();
    const user = userDoc.data() || {};
    const userName = user.displayName || user.username || "Someone";
    const avatarUrl = safeString(user.avatarUrl, 1000);

    await createNotification({
      userId: recipientId,
      title: "New Reply!",
      body: `${userName} replied to your comment`,
      type: NOTIFICATION_TYPE.SYSTEM,
      metadata: {
        recipeId,
        commentId,
        replyId: event.params.replyId,
        userId,
        actorName: userName,
        avatarUrl,
      },
    });
  }
});

const onRecipeReplyDeleted = onDocumentDeleted("recipes/{recipeId}/comments/{commentId}/replies/{replyId}", async (event) => {
  const {recipeId, commentId} = event.params;
  await db.collection("recipes").doc(recipeId).collection("comments").doc(commentId).update({
    replyCount: FieldValue.increment(-1),
  });
});

// COMMENT LIKES
const onCommentLikeCreated = onDocumentCreated("recipes/{recipeId}/comments/{commentId}/likes/{userId}", async (event) => {
  const {recipeId, commentId, userId} = event.params;
  await db.collection("recipes").doc(recipeId).collection("comments").doc(commentId).update({
    likesCount: FieldValue.increment(1),
    [`likes.${userId}`]: true,
  });
});

const onCommentLikeDeleted = onDocumentDeleted("recipes/{recipeId}/comments/{commentId}/likes/{userId}", async (event) => {
  const {recipeId, commentId, userId} = event.params;
  await db.collection("recipes").doc(recipeId).collection("comments").doc(commentId).update({
    likesCount: FieldValue.increment(-1),
    [`likes.${userId}`]: FieldValue.delete(),
  });
});

// REPLY LIKES
const onReplyLikeCreated = onDocumentCreated("recipes/{recipeId}/comments/{commentId}/replies/{replyId}/likes/{userId}", async (event) => {
  const {recipeId, commentId, replyId, userId} = event.params;
  await db.collection("recipes").doc(recipeId).collection("comments").doc(commentId).collection("replies").doc(replyId).update({
    likesCount: FieldValue.increment(1),
    [`likes.${userId}`]: true,
  });
});

const onReplyLikeDeleted = onDocumentDeleted("recipes/{recipeId}/comments/{commentId}/replies/{replyId}/likes/{userId}", async (event) => {
  const {recipeId, commentId, replyId, userId} = event.params;
  await db.collection("recipes").doc(recipeId).collection("comments").doc(commentId).collection("replies").doc(replyId).update({
    likesCount: FieldValue.increment(-1),
    [`likes.${userId}`]: FieldValue.delete(),
  });
});

// VIDEO POSTS MODERATION & SOCIAL COUNTERS
const BLOCKED_BITE_TERMS = [
  "porn",
  "xxx",
  "nsfw",
  "nude",
  "violence",
  "gore",
  "hate speech",
  "scam",
  "phishing",
];

// Word-boundary match prevents false positives like "nasi goreng" matching "gore".
const BLOCKED_BITE_TERM_REGEXES = BLOCKED_BITE_TERMS.map((term) => {
  const escaped = term.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  return new RegExp(`\\b${escaped}\\b`, "i");
});

const DEFAULT_TRUSTED_BITE_HOSTS = [
  "firebasestorage.googleapis.com",
  "storage.googleapis.com",
  "sleraapp.appspot.com",
  "sleraapp.firebasestorage.app",
];

/**
 * Checks whether a parsed hostname matches Slera's trusted media storage hosts.
 * @param {string} hostname Lowercase URL hostname.
 * @param {string[]} [extraHosts] Optional comma-split override list.
 * @return {boolean} True if first-party / trusted CDN host.
 */
function isTrustedBiteMediaHost(hostname, extraHosts) {
  const host = String(hostname || "").trim().toLowerCase();
  if (!host) return false;
  const configured = Array.isArray(extraHosts) ?
    extraHosts :
    String(process.env.TRUSTED_BITE_MEDIA_HOSTS || "")
        .split(",")
        .map((value) => value.trim().toLowerCase())
        .filter(Boolean);
  const allowedHosts = DEFAULT_TRUSTED_BITE_HOSTS.concat(configured);
  return allowedHosts.some(
      (allowed) => host === allowed || host.endsWith(`.${allowed}`),
  );
}

/**
 * Evaluates a newly created Bite post before transitioning status out of
 * pending_review. Unverified external URLs remain in pending_review instead of
 * being auto-approved solely on keyword checks.
 * @param {Object} data Raw Firestore video_posts document data.
 * @return {Object} Moderation decision with status, auditAction, and optional flags.
 */
function evaluateBiteModeration(data) {
  const payload = data || {};
  const creatorId = safeString(payload.creatorId || payload.userId, 128);
  const videoUrl = safeString(payload.videoUrl, 2000);
  const recipeId = safeString(payload.recipeId, 180);
  const combinedText = `${payload.title || ""} ${payload.caption || ""}`
      .toLowerCase();

  let parsedUrl = null;
  try {
    if (videoUrl) {
      parsedUrl = new URL(videoUrl);
    }
  } catch (_err) {
    parsedUrl = null;
  }

  const isValidHttpsUrl = Boolean(parsedUrl && parsedUrl.protocol === "https:");
  const hasProhibitedTerm = BLOCKED_BITE_TERM_REGEXES.some(
      (regex) => regex.test(combinedText),
  );

  if (!creatorId || !recipeId || !isValidHttpsUrl || hasProhibitedTerm) {
    return {
      creatorId: creatorId || "unknown",
      status: "flagged_moderation",
      auditAction: "video_post_auto_flagged",
      flagReason: hasProhibitedTerm ?
        "automated_text_policy_violation" :
        "invalid_video_post_metadata",
      moderationReason: null,
    };
  }

  if (!isTrustedBiteMediaHost(parsedUrl.hostname)) {
    return {
      creatorId,
      status: "pending_review",
      auditAction: "video_post_queued_manual_review",
      flagReason: null,
      moderationReason: "unverified_external_media_host",
    };
  }

  return {
    creatorId,
    status: "approved",
    auditAction: "video_post_auto_approved",
    flagReason: null,
    moderationReason: null,
  };
}

/**
 * Reads configured Gemini API key without throwing outside secret bindings.
 * @return {string}
 */
function readGeminiApiKeySafely() {
  try {
    const secretVal = safeString(geminiApiKey.value(), 500);
    if (secretVal) return secretVal;
  } catch (_err) {
    // Fallback to process.env below when running in tests/emulators.
  }
  return safeString(process.env.GEMINI_API_KEY, 500);
}

/**
 * Parses Gemini JSON moderation output into a structured safety verdict.
 * @param {string} rawText Raw response text from Gemini.
 * @return {Object} Parsed verdict or {valid: false}.
 */
function parseGeminiModerationVerdict(rawText) {
  const cleaned = String(rawText || "")
      .replace(/```json\s*/gi, "")
      .replace(/```/g, "")
      .trim();
  const start = cleaned.indexOf("{");
  const end = cleaned.lastIndexOf("}");
  if (start === -1 || end === -1 || end < start) {
    return {valid: false};
  }

  try {
    const parsed = JSON.parse(cleaned.slice(start, end + 1));
    if (!parsed || typeof parsed.safe !== "boolean") {
      return {valid: false};
    }
    return {
      valid: true,
      safe: parsed.safe,
      category: safeString(parsed.category, 60) || "none",
      reason: safeString(parsed.reason, 200) || "",
    };
  } catch (_err) {
    return {valid: false};
  }
}

/**
 * Inspects Bite metadata (and trusted-host thumbnail image when available)
 * using Gemini before approving a post.
 * @param {Object} params Moderation inputs and optional dependencies.
 * @return {Promise<Object>} Availability and safety classification result.
 */
async function moderateBiteWithGemini({
  data,
  apiKey = "",
  genAI = null,
  httpClient = axios,
}) {
  const key = safeString(apiKey, 500);
  if (!key && !genAI) {
    return {available: false, reason: "ai_moderation_unavailable"};
  }

  const payload = data || {};
  const prompt = [
    "You are moderating a culinary short-video post (Bite) for Slera.",
    "Evaluate whether the title, caption, and thumbnail image (if attached)",
    "contain adult/NSFW content, graphic violence, hate speech, spam/scam,",
    "or non-food abusive material.",
    "Respond ONLY with valid JSON:",
    "{\"safe\": true|false, \"category\": \"none|adult|violence|hate|scam|other\",",
    "\"reason\": \"short summary\"}",
    `Title: ${safeString(payload.title, 200)}`,
    `Caption: ${safeString(payload.caption, 600)}`,
    `RecipeId: ${safeString(payload.recipeId, 180)}`,
  ].join("\n");

  const parts = [{text: prompt}];
  const thumbUrlRaw = safeString(payload.thumbnailUrl, 2000);
  if (thumbUrlRaw && httpClient && typeof httpClient.get === "function") {
    try {
      const parsedThumb = new URL(thumbUrlRaw);
      if (
        parsedThumb.protocol === "https:" &&
        isTrustedBiteMediaHost(parsedThumb.hostname)
      ) {
        const resp = await httpClient.get(thumbUrlRaw, {
          responseType: "arraybuffer",
          timeout: 4000,
          maxContentLength: 5 * 1024 * 1024,
        });
        const headers = (resp && resp.headers) || {};
        const contentType = safeString(headers["content-type"], 80) || "image/jpeg";
        if (resp && resp.data && contentType.startsWith("image/")) {
          parts.push({
            inlineData: {
              mimeType: contentType.split(";")[0],
              data: Buffer.from(resp.data).toString("base64"),
            },
          });
        }
      }
    } catch (_err) {
      // Proceed with text/metadata moderation if thumbnail fetch fails.
    }
  }

  try {
    const client = genAI || new GoogleGenerativeAI(key);
    const {result} = await runWithModelFallback(
        "moderation",
        (modelName) => {
          const model = client.getGenerativeModel({
            model: modelName,
            generationConfig: {responseMimeType: "application/json"},
          });
          return model.generateContent(parts);
        },
        {explicitModel: process.env.GEMINI_MODERATION_MODEL},
    );
    const rawText = result && result.response && typeof result.response.text === "function" ?
      result.response.text() :
      "";
    const parsed = parseGeminiModerationVerdict(rawText);
    if (!parsed.valid) {
      return {available: false, reason: "ai_moderation_unavailable"};
    }
    return {
      available: true,
      safe: parsed.safe,
      category: parsed.category,
      reason: parsed.reason,
    };
  } catch (err) {
    logger.warn("Bite Gemini moderation failed", {
      error: safeString(err && err.message, 200),
    });
    return {available: false, reason: "ai_moderation_unavailable"};
  }
}

/**
 * Runs deterministic checks first, then Gemini safety screening before
 * approving a Bite uploaded to a trusted media host.
 * @param {Object} params Pipeline inputs and injectable AI checker.
 * @return {Promise<Object>} Final moderation decision.
 */
async function runBiteModerationPipeline({
  data,
  apiKey = "",
  moderateWithGemini = null,
}) {
  const baseDecision = evaluateBiteModeration(data);
  if (baseDecision.status !== "approved") {
    return baseDecision;
  }

  const checker = moderateWithGemini ||
    ((biteData) => moderateBiteWithGemini({data: biteData, apiKey}));
  const verdict = await checker(data);

  if (!verdict || !verdict.available) {
    return {
      creatorId: baseDecision.creatorId,
      status: "pending_review",
      auditAction: "video_post_queued_ai_unavailable",
      flagReason: null,
      moderationReason: "ai_moderation_unavailable",
    };
  }

  if (!verdict.safe) {
    return {
      creatorId: baseDecision.creatorId,
      status: "flagged_moderation",
      auditAction: "video_post_ai_flagged",
      flagReason: "automated_ai_safety_violation",
      moderationReason: safeString(verdict.reason || verdict.category, 200) || null,
    };
  }

  return baseDecision;
}

const onVideoPostCreated = onDocumentCreated(
    {
      document: "video_posts/{postId}",
      secrets: [geminiApiKey],
    },
    async (event) => {
      if (!event.data) return;
      const {postId} = event.params;
      const data = event.data.data() || {};
      const currentStatus = safeString(data.status, 60) || "pending_review";
      if (currentStatus !== "pending_review") return;

      const decision = await runBiteModerationPipeline({
        data,
        apiKey: readGeminiApiKeySafely(),
      });
      const updatePayload = {
        status: decision.status,
        moderatedAt: FieldValue.serverTimestamp(),
      };
      if (decision.flagReason) {
        updatePayload.flagReason = decision.flagReason;
      }
      if (decision.moderationReason) {
        updatePayload.moderationReason = decision.moderationReason;
      }

      await Promise.all([
        event.data.ref.update(updatePayload),
        db.collection("audit_logs").add({
          action: decision.auditAction,
          postId,
          creatorId: decision.creatorId,
          timestamp: FieldValue.serverTimestamp(),
        }),
      ]);
    },
);

const onVideoLikeCreated = onDocumentCreated(
    "video_posts/{postId}/likes/{userId}",
    async (event) => {
      const {postId, userId} = event.params;
      const postRef = db.collection("video_posts").doc(postId);

      const [, postDoc] = await Promise.all([
        postRef.set({
          likesCount: FieldValue.increment(1),
        }, {merge: true}),
        postRef.get(),
      ]);

      const post = postDoc.data() || {};
      const creatorId = safeString(post.creatorId || post.userId, 128);
      const title = safeString(post.title || post.caption, 80) || "your Bite";

      if (creatorId && creatorId !== userId) {
        const userDoc = await db.collection("users_public").doc(userId).get();
        const user = userDoc.data() || {};
        const userName = user.displayName || user.username || "Someone";
        const avatarUrl = safeString(user.avatarUrl, 1000);

        await createNotification({
          userId: creatorId,
          title: "New Bite Like!",
          body: `${userName} liked ${title}`,
          type: NOTIFICATION_TYPE.SYSTEM,
          metadata: {
            postId,
            biteId: postId,
            userId,
            likerId: userId,
            actorName: userName,
            avatarUrl,
          },
        });
      }
    },
);

const onVideoLikeDeleted = onDocumentDeleted(
    "video_posts/{postId}/likes/{userId}",
    async (event) => {
      const {postId} = event.params;
      await db.collection("video_posts").doc(postId).set({
        likesCount: FieldValue.increment(-1),
      }, {merge: true});
    },
);

const onVideoSaveCreated = onDocumentCreated(
    "users/{userId}/saved_bites/{postId}",
    async (event) => {
      const {postId} = event.params;
      await db.collection("video_posts").doc(postId).set({
        savesCount: FieldValue.increment(1),
      }, {merge: true});
    },
);

const onVideoSaveDeleted = onDocumentDeleted(
    "users/{userId}/saved_bites/{postId}",
    async (event) => {
      const {postId} = event.params;
      await db.collection("video_posts").doc(postId).set({
        savesCount: FieldValue.increment(-1),
      }, {merge: true});
    },
);

/**
 * Counts distinct reporters from video_reports documents so one user cannot
 * auto-flag a Bite by filing repeated duplicate reports.
 * @param {Array<Object>} docs Snapshot docs.
 * @return {number} Unique reporter count.
 */
function countUniqueVideoReporters(docs) {
  const unique = new Set();
  for (const doc of Array.isArray(docs) ? docs : []) {
    const data = doc && typeof doc.data === "function" ? (doc.data() || {}) : (doc || {});
    const reporterId = safeString(data.reporterUserId, 180);
    if (reporterId) {
      unique.add(`u:${reporterId}`);
    } else if (doc && doc.id) {
      unique.add(`doc:${doc.id}`);
    }
  }
  return unique.size;
}

// VIDEO REPORTS MODERATION TRIGGER
const onVideoReportCreated = onDocumentCreated("video_reports/{reportId}", async (event) => {
  if (!event.data) return;
  const reportData = event.data.data() || {};
  const postId = safeString(reportData.postId, 180);
  if (!postId) return;

  const reportsSnapshot = await db
      .collection("video_reports")
      .where("postId", "==", postId)
      .limit(50)
      .get();

  const reportCount = reportsSnapshot.size;
  const uniqueReporterCount = countUniqueVideoReporters(reportsSnapshot.docs);

  const writes = [
    db.collection("audit_logs").add({
      action: "video_report_created",
      reportId: event.params.reportId,
      postId: postId,
      reporterUserId: reportData.reporterUserId || "anonymous",
      totalReportsForPost: reportCount,
      uniqueReportersForPost: uniqueReporterCount,
      timestamp: FieldValue.serverTimestamp(),
    }),
  ];

  // Auto-flag post only once >= 3 distinct reporters have reported it
  if (uniqueReporterCount >= 3) {
    const postRef = db.collection("video_posts").doc(postId);
    const postSnap = await postRef.get();
    if (postSnap.exists) {
      writes.push(
          postRef.update({
            status: "flagged_moderation",
            flaggedAt: FieldValue.serverTimestamp(),
            flagReason: "exceeded_user_report_threshold",
          }),
          db.collection("audit_logs").add({
            action: "video_post_auto_flagged",
            postId: postId,
            totalReports: reportCount,
            uniqueReporters: uniqueReporterCount,
            timestamp: FieldValue.serverTimestamp(),
          }),
      );
    }
  }

  await Promise.all(writes);
});

/**
 * Resolves the target collection and document ID for a user repost document.
 * @param {string} repostId Document ID from users/{userId}/reposts/{repostId}.
 * @param {Object} data Raw repost document data.
 * @return {{collectionName: string, docId: string}|null} Target reference parts.
 */
function resolveRepostTarget(repostId, data) {
  const payload = data || {};
  const rawTargetId = safeString(payload.targetId || repostId, 180);
  if (!rawTargetId) return null;

  const targetType = safeString(payload.targetType, 40).toLowerCase();
  let collectionName = "recipes";
  if (targetType === "post") {
    collectionName = "posts";
  } else if (targetType === "bite") {
    collectionName = "video_posts";
  }
  const docId =
    collectionName === "recipes" && rawTargetId.includes("_var_") ?
      rawTargetId.split("_var_")[0] :
      rawTargetId;
  if (!docId) return null;
  return {collectionName, docId};
}

// REPOSTS
const onUserRepostCreated = onDocumentCreated(
    "users/{userId}/reposts/{repostId}",
    async (event) => {
      if (!event.data) return;
      const target = resolveRepostTarget(
          event.params.repostId,
          event.data.data(),
      );
      if (!target) return;

      const targetRef = db.collection(target.collectionName).doc(target.docId);
      await db.runTransaction(async (tx) => {
        const snap = await tx.get(targetRef);
        if (!snap.exists) {
          logger.info("Skipping repost increment for missing target", target);
          return;
        }
        tx.update(targetRef, {
          repostsCount: FieldValue.increment(1),
        });
      });
    },
);

const onUserRepostDeleted = onDocumentDeleted(
    "users/{userId}/reposts/{repostId}",
    async (event) => {
      if (!event.data) return;
      const target = resolveRepostTarget(
          event.params.repostId,
          event.data.data(),
      );
      if (!target) return;

      const targetRef = db.collection(target.collectionName).doc(target.docId);
      await db.runTransaction(async (tx) => {
        const snap = await tx.get(targetRef);
        if (!snap.exists) {
          logger.info("Skipping repost decrement for missing target", target);
          return;
        }
        const current = Number((snap.data() || {}).repostsCount || 0);
        const next = Number.isFinite(current) && current > 0 ? current - 1 : 0;
        tx.update(targetRef, {repostsCount: next});
      });
    },
);

// POSTS SOCIAL COUNTERS & NOTIFICATIONS
const onPostLikeCreated = onDocumentCreated(
    "posts/{postId}/likes/{userId}",
    async (event) => {
      const {postId, userId} = event.params;
      const postRef = db.collection("posts").doc(postId);

      const [, postDoc] = await Promise.all([
        postRef.update({likeCount: FieldValue.increment(1)}),
        postRef.get(),
      ]);

      const post = postDoc.data() || {};
      const authorId = post.userId;

      if (authorId && authorId !== userId) {
        const userDoc = await db.collection("users_public").doc(userId).get();
        const user = userDoc.data() || {};
        const userName = user.displayName || user.username || "Someone";
        const avatarUrl = safeString(user.avatarUrl, 1000);

        await createNotification({
          userId: authorId,
          title: "New Like!",
          body: `${userName} liked your post`,
          type: NOTIFICATION_TYPE.SYSTEM,
          metadata: {
            postId,
            recipeId: post.recipeId || "",
            userId,
            likerId: userId,
            actorName: userName,
            avatarUrl,
          },
        });
      }
    },
);

const onPostLikeDeleted = onDocumentDeleted(
    "posts/{postId}/likes/{userId}",
    async (event) => {
      const {postId} = event.params;
      const postRef = db.collection("posts").doc(postId);
      await db.runTransaction(async (tx) => {
        const snap = await tx.get(postRef);
        if (!snap.exists) return;
        const current = Number((snap.data() || {}).likeCount || 0);
        const next = Number.isFinite(current) && current > 0 ? current - 1 : 0;
        tx.update(postRef, {likeCount: next});
      });
    },
);

const onPostCommentCreated = onDocumentCreated(
    "posts/{postId}/comments/{commentId}",
    async (event) => {
      const {postId, commentId} = event.params;
      const {userId} = event.data.data() || {};
      const postRef = db.collection("posts").doc(postId);

      const [, postDoc] = await Promise.all([
        postRef.update({commentsCount: FieldValue.increment(1)}),
        postRef.get(),
      ]);

      const post = postDoc.data() || {};
      const authorId = post.userId;

      if (authorId && userId && authorId !== userId) {
        const userDoc = await db.collection("users_public").doc(userId).get();
        const user = userDoc.data() || {};
        const userName = user.displayName || user.username || "Someone";
        const avatarUrl = safeString(user.avatarUrl, 1000);

        await createNotification({
          userId: authorId,
          title: "New Comment!",
          body: `${userName} commented on your post`,
          type: NOTIFICATION_TYPE.SYSTEM,
          metadata: {
            postId,
            recipeId: post.recipeId || "",
            commentId,
            userId,
            actorName: userName,
            avatarUrl,
          },
        });
      }
    },
);

const onPostCommentDeleted = onDocumentDeleted(
    "posts/{postId}/comments/{commentId}",
    async (event) => {
      const {postId} = event.params;
      const postRef = db.collection("posts").doc(postId);
      await db.runTransaction(async (tx) => {
        const snap = await tx.get(postRef);
        if (!snap.exists) return;
        const current = Number((snap.data() || {}).commentsCount || 0);
        const next = Number.isFinite(current) && current > 0 ? current - 1 : 0;
        tx.update(postRef, {commentsCount: next});
      });
    },
);

const onPostReplyCreated = onDocumentCreated(
    "posts/{postId}/comments/{commentId}/replies/{replyId}",
    async (event) => {
      const {postId, commentId, replyId} = event.params;
      const {userId} = event.data.data() || {};
      const commentRef = db
          .collection("posts")
          .doc(postId)
          .collection("comments")
          .doc(commentId);

      const [, commentDoc] = await Promise.all([
        commentRef.update({replyCount: FieldValue.increment(1)}),
        commentRef.get(),
      ]);

      const comment = commentDoc.data() || {};
      const recipientId = comment.userId;

      if (recipientId && userId && recipientId !== userId) {
        const userDoc = await db.collection("users_public").doc(userId).get();
        const user = userDoc.data() || {};
        const userName = user.displayName || user.username || "Someone";
        const avatarUrl = safeString(user.avatarUrl, 1000);

        await createNotification({
          userId: recipientId,
          title: "New Reply!",
          body: `${userName} replied to your comment`,
          type: NOTIFICATION_TYPE.SYSTEM,
          metadata: {
            postId,
            commentId,
            replyId,
            userId,
            actorName: userName,
            avatarUrl,
          },
        });
      }
    },
);

const onPostReplyDeleted = onDocumentDeleted(
    "posts/{postId}/comments/{commentId}/replies/{replyId}",
    async (event) => {
      const {postId, commentId} = event.params;
      const commentRef = db
          .collection("posts")
          .doc(postId)
          .collection("comments")
          .doc(commentId);
      await db.runTransaction(async (tx) => {
        const snap = await tx.get(commentRef);
        if (!snap.exists) return;
        const current = Number((snap.data() || {}).replyCount || 0);
        const next = Number.isFinite(current) && current > 0 ? current - 1 : 0;
        tx.update(commentRef, {replyCount: next});
      });
    },
);

const onPostCommentLikeCreated = onDocumentCreated(
    "posts/{postId}/comments/{commentId}/likes/{userId}",
    async (event) => {
      const {postId, commentId, userId} = event.params;
      await db
          .collection("posts")
          .doc(postId)
          .collection("comments")
          .doc(commentId)
          .update({
            likesCount: FieldValue.increment(1),
            [`likes.${userId}`]: true,
          });
    },
);

const onPostCommentLikeDeleted = onDocumentDeleted(
    "posts/{postId}/comments/{commentId}/likes/{userId}",
    async (event) => {
      const {postId, commentId, userId} = event.params;
      await db
          .collection("posts")
          .doc(postId)
          .collection("comments")
          .doc(commentId)
          .update({
            likesCount: FieldValue.increment(-1),
            [`likes.${userId}`]: FieldValue.delete(),
          });
    },
);

const onPostReplyLikeCreated = onDocumentCreated(
    "posts/{postId}/comments/{commentId}/replies/{replyId}/likes/{userId}",
    async (event) => {
      const {postId, commentId, replyId, userId} = event.params;
      await db
          .collection("posts")
          .doc(postId)
          .collection("comments")
          .doc(commentId)
          .collection("replies")
          .doc(replyId)
          .update({
            likesCount: FieldValue.increment(1),
            [`likes.${userId}`]: true,
          });
    },
);

const onPostReplyLikeDeleted = onDocumentDeleted(
    "posts/{postId}/comments/{commentId}/replies/{replyId}/likes/{userId}",
    async (event) => {
      const {postId, commentId, replyId, userId} = event.params;
      await db
          .collection("posts")
          .doc(postId)
          .collection("comments")
          .doc(commentId)
          .collection("replies")
          .doc(replyId)
          .update({
            likesCount: FieldValue.increment(-1),
            [`likes.${userId}`]: FieldValue.delete(),
          });
    },
);

module.exports = {
  isTrustedBiteMediaHost,
  evaluateBiteModeration,
  parseGeminiModerationVerdict,
  moderateBiteWithGemini,
  runBiteModerationPipeline,
  resolveRepostTarget,
  onRecipeRatingWritten,
  onRecipeLikeCreated,
  onRecipeLikeDeleted,
  onRecipeSaveCreated,
  onRecipeSaveDeleted,
  onRecipePlanCreated,
  onRecipePlanDeleted,
  onRecipeCommentCreated,
  onRecipeCommentDeleted,
  onRecipeReplyCreated,
  onRecipeReplyDeleted,
  onCommentLikeCreated,
  onCommentLikeDeleted,
  onReplyLikeCreated,
  onReplyLikeDeleted,
  onVideoPostCreated,
  onVideoLikeCreated,
  onVideoLikeDeleted,
  onVideoSaveCreated,
  onVideoSaveDeleted,
  countUniqueVideoReporters,
  onVideoReportCreated,
  onUserRepostCreated,
  onUserRepostDeleted,
  onPostLikeCreated,
  onPostLikeDeleted,
  onPostCommentCreated,
  onPostCommentDeleted,
  onPostReplyCreated,
  onPostReplyDeleted,
  onPostCommentLikeCreated,
  onPostCommentLikeDeleted,
  onPostReplyLikeCreated,
  onPostReplyLikeDeleted,
};
