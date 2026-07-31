const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {
  db,
  NOTIFICATION_TYPE,
  safeString,
  createNotification,
} = require("./config");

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
  onFollowCreated,
  onChatMessageCreated,
};
