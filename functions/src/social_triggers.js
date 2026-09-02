const {
  onDocumentCreated,
  onDocumentDeleted,
  onDocumentWritten,
} = require("firebase-functions/v2/firestore");
const {
  db,
  FieldValue,
  NOTIFICATION_TYPE,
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

  await recipeRef.update({
    likesCount: FieldValue.increment(1),
  });

  // Notify author
  const recipeDoc = await recipeRef.get();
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

  await recipeRef.update({
    commentsCount: FieldValue.increment(1),
  });

  // Notify author
  const recipeDoc = await recipeRef.get();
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

  await commentRef.update({
    replyCount: FieldValue.increment(1),
  });

  // Notify original commenter
  const commentDoc = await commentRef.get();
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

// VIDEO REPORTS MODERATION TRIGGER
const onVideoReportCreated = onDocumentCreated("video_reports/{reportId}", async (event) => {
  if (!event.data) return;
  const reportData = event.data.data() || {};
  const postId = safeString(reportData.postId, 180);
  if (!postId) return;

  const reportsSnapshot = await db
      .collection("video_reports")
      .where("postId", "==", postId)
      .get();

  const reportCount = reportsSnapshot.size;

  // Audit log entry
  await db.collection("audit_logs").add({
    action: "video_report_created",
    reportId: event.params.reportId,
    postId: postId,
    reporterUserId: reportData.reporterUserId || "anonymous",
    totalReportsForPost: reportCount,
    timestamp: FieldValue.serverTimestamp(),
  });

  // Auto-flag post if report count threshold reached (>= 3 reports)
  if (reportCount >= 3) {
    await db.collection("video_posts").doc(postId).update({
      status: "flagged_moderation",
      flaggedAt: FieldValue.serverTimestamp(),
      flagReason: "exceeded_user_report_threshold",
    });

    await db.collection("audit_logs").add({
      action: "video_post_auto_flagged",
      postId: postId,
      totalReports: reportCount,
      timestamp: FieldValue.serverTimestamp(),
    });
  }
});

module.exports = {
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
  onVideoReportCreated,
};
