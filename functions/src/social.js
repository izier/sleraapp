const {onRequest} = require("firebase-functions/v2/https");
const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {
  db,
  NOTIFICATION_TYPE,
  safeString,
  createNotification,
} = require("./config");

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
      let description = "AI-powered cooking companion and social media recipe ecosystem.";
      let imageUrl = "";

      try {
        if (type === "bite") {
          const doc = await db.collection("video_posts").doc(id).get();
          if (doc.exists) {
            const data = doc.data() || {};
            title = safeString(data.caption, 100) || `Bite by ${safeString(data.creatorName, 50) || "Chef"}`;
            description = `Watch cooking bite by ${safeString(data.creatorName, 50) || "Chef"} on Slera!`;
            imageUrl = safeString(data.thumbnail || data.creatorAvatar, 1000);
          }
        } else {
          const doc = await db.collection("recipes").doc(id).get();
          if (doc.exists) {
            const data = doc.data() || {};
            title = safeString(data.title, 120) || "Recipe on Slera";
            description = safeString(data.description, 300) || "Check out this delicious recipe on Slera!";
            const rawImage = data.mainImageUrl || (Array.isArray(data.imageUrls) ? data.imageUrls[0] : null);
            imageUrl = safeString(rawImage, 1000);
          }
        }
      } catch (_) {
        // Fallback to defaults on error
      }

      const safeTitle = title.replace(/"/g, "&quot;");
      const safeDesc = description.replace(/"/g, "&quot;");
      const safeImage = imageUrl.replace(/"/g, "&quot;");
      const ogImageMeta = safeImage ?
        `  <meta property="og:image" content="${safeImage}">\n` :
        "";
      const twitterImageMeta = safeImage ?
        `  <meta name="twitter:image" content="${safeImage}">\n` :
        "";
      const bodyImageTag = safeImage ?
        `  <img src="${safeImage}" style="max-width: 100%; height: auto; border-radius: 12px; margin-top: 16px;" alt="${safeTitle}">\n` :
        "";

      const html = `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>${safeTitle} | Slera</title>
  <meta property="og:site_name" content="Slera">
  <meta property="og:title" content="${safeTitle}">
  <meta property="og:description" content="${safeDesc}">
${ogImageMeta}  <meta property="og:type" content="article">
  <meta name="twitter:card" content="${safeImage ? "summary_large_image" : "summary"}">
  <meta name="twitter:title" content="${safeTitle}">
  <meta name="twitter:description" content="${safeDesc}">
${twitterImageMeta}</head>
<body style="font-family: system-ui, sans-serif; text-align: center; padding: 40px; background-color: #000; color: #fff;">
  <h2>${safeTitle}</h2>
  <p>${safeDesc}</p>
${bodyImageTag}</body>
</html>`;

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

      const roomDoc = await db.collection("chat_rooms").doc(roomId).get();
      const room = roomDoc.data() || {};
      const participants = Array.isArray(room.participantIds) ?
        room.participantIds.map((id) => safeString(id, 128)) :
        [];

      const recipients = participants.filter((id) => id && id !== senderId);
      if (recipients.length === 0) return;

      const senderDoc = await db
          .collection("users_public")
          .doc(senderId)
          .get();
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
};

