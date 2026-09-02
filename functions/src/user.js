const {onRequest} = require("firebase-functions/v2/https");
const {
  db,
  FieldValue,
  USERNAME_LOOKUP_REGION,
  safeString,
  normalizeUsername,
  validUsername,
  verifyRequestUser,
} = require("./config");

const resolveusername = onRequest(
    {
      cors: true,
      region: USERNAME_LOOKUP_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const username = normalizeUsername(req.body && req.body.username);

      if (!validUsername(username)) {
        return res.status(400).json({error: "invalid-username"});
      }

      const reservationDoc = await db.collection("usernames").doc(username).get();
      const reservation = reservationDoc.data() || {};
      const userId = safeString(reservation.userId, 128);

      if (!reservationDoc.exists || !userId) {
        return res.status(404).json({error: "username-not-found"});
      }

      const userDoc = await db.collection("users").doc(userId).get();
      const email = safeString((userDoc.data() || {}).email, 320);
      if (!email.includes("@")) {
        return res.status(404).json({error: "email-not-found"});
      }

      res.set("Cache-Control", "public, max-age=60, s-maxage=120");
      return res.status(200).json({email});
    },
);

const updateusername = onRequest(
    {
      cors: true,
      region: USERNAME_LOOKUP_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyRequestUser(req);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const username = normalizeUsername(req.body && req.body.username);
      if (!validUsername(username)) {
        return res.status(400).json({error: "invalid-username"});
      }

      const result = await db.runTransaction(async (transaction) => {
        const userRef = db.collection("users").doc(decoded.uid);
        const publicRef = db.collection("users_public").doc(decoded.uid);
        const usernameRef = db.collection("usernames").doc(username);

        const userSnapshot = await transaction.get(userRef);
        const usernameSnapshot = await transaction.get(usernameRef);
        if (!userSnapshot.exists) {
          return {status: 404, body: {error: "user-not-found"}};
        }

        const userData = userSnapshot.data() || {};
        const currentUsername = normalizeUsername(userData.username);

        if (usernameSnapshot.exists) {
          const ownerId = safeString(usernameSnapshot.data().userId, 128);
          if (ownerId !== decoded.uid) {
            return {status: 409, body: {error: "username-already-in-use"}};
          }
        }

        if (currentUsername && currentUsername !== username) {
          const currentUsernameRef = db.collection("usernames").doc(currentUsername);
          const currentUsernameSnapshot = await transaction.get(currentUsernameRef);
          const ownerId = currentUsernameSnapshot.exists ?
            safeString(currentUsernameSnapshot.data().userId, 128) :
            "";

          if (ownerId === decoded.uid) {
            transaction.delete(currentUsernameRef);
          }
        }

        const now = FieldValue.serverTimestamp();
        transaction.set(
            usernameRef,
            {
              userId: decoded.uid,
              createdAt: usernameSnapshot.exists ?
                usernameSnapshot.data().createdAt || now :
                now,
              updatedAt: now,
            },
            {merge: true},
        );
        transaction.set(
            userRef,
            {
              username,
              updatedAt: now,
            },
            {merge: true},
        );
        transaction.set(
            publicRef,
            {
              username,
              displayName: safeString(userData.displayName, 100) || username,
              updatedAt: now,
            },
            {merge: true},
        );

        return {status: 200, body: {username}};
      });

      return res.status(result.status).json(result.body);
    },
);

module.exports = {
  resolveusername,
  updateusername,
};
