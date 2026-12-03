const {onRequest} = require("firebase-functions/v2/https");
const crypto = require("crypto");
const {
  db,
  FieldValue,
  HOUSEHOLD_REGION,
  safeString,
  entitlementForUserData,
  verifyServerAuth,
  createNotification,
  NOTIFICATION_TYPE,
} = require("./config");

const invitehouseholdmember = onRequest(
    {
      cors: true,
      region: HOUSEHOLD_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const householdId = safeString(req.body && req.body.householdId, 128);
      const invitedUserId = safeString(req.body && req.body.userId, 128);
      if (!householdId || !invitedUserId || invitedUserId === decoded.uid) {
        return res.status(400).json({error: "invalid-request"});
      }

      const householdRef = db.collection("households").doc(householdId);
      const invitedUserRef = db.collection("users").doc(invitedUserId);
      const inviteId = `${householdId}_${invitedUserId}`;
      const inviteRef = db.collection("household_invitations").doc(inviteId);

      const result = await db.runTransaction(async (transaction) => {
        const [
          householdSnapshot,
          invitedSnapshot,
          callerUserSnapshot,
        ] = await transaction.getAll(
            householdRef,
            invitedUserRef,
            db.collection("users").doc(decoded.uid),
        );
        if (!householdSnapshot.exists || !invitedSnapshot.exists) {
          return {status: 404, body: {error: "not-found"}};
        }

        const household = householdSnapshot.data() || {};
        const ownerId = safeString(household.ownerId, 128);
        if (ownerId !== decoded.uid) {
          return {status: 403, body: {error: "forbidden"}};
        }

        const memberIds = Array.isArray(household.memberIds) ?
          household.memberIds.map((id) => safeString(id, 128)).filter(Boolean) :
          [];

        if (memberIds.includes(invitedUserId)) {
          return {status: 409, body: {error: "already-member"}};
        }

        const ownerSnapshot = callerUserSnapshot;
        const ownerData = ownerSnapshot.data() || {};
        const entitlement = entitlementForUserData(ownerData);

        if (memberIds.length >= entitlement.maxAccounts) {
          return {
            status: 409,
            body: {
              error: "member-limit",
              maxAccounts: entitlement.maxAccounts,
            },
          };
        }

        const invitedUserData = invitedSnapshot.data() || {};
        const householdName = safeString(household.name, 120) || "Kitchen";
        const inviterName = safeString(ownerData.displayName || ownerData.username, 100) || "Kitchen Owner";

        transaction.set(inviteRef, {
          id: inviteId,
          householdId,
          householdName,
          inviterId: ownerId,
          inviterName,
          invitedUserId,
          invitedUsername: safeString(invitedUserData.username, 50) || "",
          status: "pending",
          createdAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        });

        return {
          status: 200,
          body: {
            ok: true,
            pending: true,
            inviteId,
            householdName,
            invitedUsername: invitedUserData.username,
          },
        };
      });

      if (result.status === 200 && result.body && result.body.ok) {
        await createNotification({
          userId: invitedUserId,
          title: "Kitchen Invitation",
          body: `${result.body.householdName}: You were invited to join!`,
          type: NOTIFICATION_TYPE.SYSTEM,
          metadata: {
            action: "household_invite",
            inviteId: result.body.inviteId,
            householdId,
          },
        });
      }

      return res.status(result.status).json(result.body);
    },
);

const removehouseholdmember = onRequest(
    {
      cors: true,
      region: HOUSEHOLD_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const householdId = safeString(req.body && req.body.householdId, 128);
      const memberId = safeString(req.body && req.body.userId, 128);
      if (!householdId || !memberId) {
        return res.status(400).json({error: "invalid-request"});
      }

      const householdRef = db.collection("households").doc(householdId);
      const memberRef = db.collection("users").doc(memberId);

      const result = await db.runTransaction(async (transaction) => {
        const [
          householdSnapshot,
          memberSnapshot,
        ] = await transaction.getAll(householdRef, memberRef);
        if (!householdSnapshot.exists || !memberSnapshot.exists) {
          return {status: 404, body: {error: "not-found"}};
        }

        const household = householdSnapshot.data() || {};
        const ownerId = safeString(household.ownerId, 128);

        const isOwner = ownerId === decoded.uid;
        const isSelfLeaving = memberId === decoded.uid;
        if (!isOwner && !isSelfLeaving) {
          return {status: 403, body: {error: "forbidden"}};
        }
        if (memberId === ownerId) {
          return {status: 400, body: {error: "owner-cannot-leave"}};
        }

        const memberIds = Array.isArray(household.memberIds) ?
          household.memberIds.map((id) => safeString(id, 128)).filter(Boolean) :
          [];
        const nextMemberIds = memberIds.filter((id) => id !== memberId);
        if (!nextMemberIds.includes(ownerId)) {
          return {status: 400, body: {error: "invalid-request"}};
        }

        transaction.update(householdRef, {
          memberIds: nextMemberIds,
          updatedAt: FieldValue.serverTimestamp(),
        });

        const member = memberSnapshot.data() || {};
        if (safeString(member.currentHouseholdId, 128) === householdId) {
          transaction.update(memberRef, {
            currentHouseholdId: null,
          });
        }

        return {
          status: 200,
          body: {ok: true, memberCount: nextMemberIds.length},
        };
      });

      return res.status(result.status).json(result.body);
    },
);

const joinhousehold = onRequest(
    {
      cors: true,
      region: HOUSEHOLD_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const requestedCode = safeString(
          (req.body && (req.body.inviteCode || req.body.householdId)) || "",
          128,
      ).trim();
      if (!requestedCode || requestedCode.startsWith("private_")) {
        return res.status(400).json({error: "invalid-household-id"});
      }

      let householdId = requestedCode;
      let matchedBySecretCode = false;
      const codeQuery = await db
          .collection("households")
          .where("inviteCode", "==", requestedCode.toUpperCase())
          .limit(1)
          .get();
      if (!codeQuery.empty) {
        householdId = codeQuery.docs[0].id;
        matchedBySecretCode = true;
      }

      const pendingInviteSnap = await db
          .collection("household_invitations")
          .where("householdId", "==", householdId)
          .where("invitedUserId", "==", decoded.uid)
          .where("status", "==", "pending")
          .limit(1)
          .get();
      const pendingInviteRef = pendingInviteSnap.empty ?
        null :
        pendingInviteSnap.docs[0].ref;

      const householdRef = db.collection("households").doc(householdId);
      const userRef = db.collection("users").doc(decoded.uid);

      const result = await db.runTransaction(async (transaction) => {
        const [
          householdSnapshot,
          userSnapshot,
        ] = await transaction.getAll(householdRef, userRef);
        if (!householdSnapshot.exists || !userSnapshot.exists) {
          return {status: 404, body: {error: "household-not-found"}};
        }

        const household = householdSnapshot.data() || {};
        const ownerId = safeString(household.ownerId, 128);
        const ownerSnapshot = await transaction.get(
            db.collection("users").doc(ownerId),
        );
        const entitlement = entitlementForUserData(ownerSnapshot.data() || {});
        const memberIds = Array.isArray(household.memberIds) ?
          household.memberIds.map((id) => safeString(id, 128)).filter(Boolean) :
          [];

        if (memberIds.includes(decoded.uid)) {
          transaction.update(userRef, {
            currentHouseholdId: householdId,
          });
          return {
            status: 200,
            body: {
              ok: true,
              alreadyMember: true,
              householdName: safeString(household.name, 120) || "Kitchen",
            },
          };
        }

        const secretInviteMatches = matchedBySecretCode || (
          typeof household.inviteCode === "string" &&
          household.inviteCode.length > 0 &&
          household.inviteCode.toUpperCase() === requestedCode.toUpperCase()
        );
        if (!secretInviteMatches && !pendingInviteRef) {
          return {
            status: 403,
            body: {error: "invitation-required"},
          };
        }

        if (memberIds.length >= entitlement.maxAccounts) {
          return {
            status: 409,
            body: {
              error: "member-limit",
              maxAccounts: entitlement.maxAccounts,
            },
          };
        }

        const nextMemberIds = [...memberIds, decoded.uid];
        if (pendingInviteRef) {
          transaction.update(pendingInviteRef, {
            status: "accepted",
            updatedAt: FieldValue.serverTimestamp(),
          });
        }
        transaction.update(householdRef, {
          memberIds: nextMemberIds,
          updatedAt: FieldValue.serverTimestamp(),
        });
        transaction.update(userRef, {
          currentHouseholdId: householdId,
        });

        return {
          status: 200,
          body: {
            ok: true,
            householdId,
            householdName: safeString(household.name, 120) || "Kitchen",
            memberCount: nextMemberIds.length,
          },
        };
      });

      return res.status(result.status).json(result.body);
    },
);

const accepthouseholdinvite = onRequest(
    {
      cors: true,
      region: HOUSEHOLD_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const inviteId = safeString(req.body && req.body.inviteId, 128);
      if (!inviteId) {
        return res.status(400).json({error: "invalid-request"});
      }

      const inviteRef = db.collection("household_invitations").doc(inviteId);
      const userRef = db.collection("users").doc(decoded.uid);

      const result = await db.runTransaction(async (transaction) => {
        const [
          inviteSnapshot,
          userSnapshot,
        ] = await transaction.getAll(inviteRef, userRef);
        if (!inviteSnapshot.exists || !userSnapshot.exists) {
          return {status: 404, body: {error: "invite-not-found"}};
        }

        const invite = inviteSnapshot.data() || {};
        if (invite.invitedUserId !== decoded.uid) {
          return {status: 403, body: {error: "forbidden"}};
        }
        if (invite.status !== "pending") {
          return {
            status: 400,
            body: {error: "invite-not-pending", status: invite.status},
          };
        }

        const householdRef = db.collection("households")
            .doc(invite.householdId);
        const householdSnapshot = await transaction.get(householdRef);
        if (!householdSnapshot.exists) {
          return {status: 404, body: {error: "household-not-found"}};
        }

        const household = householdSnapshot.data() || {};
        const ownerId = safeString(household.ownerId, 128);
        const ownerSnapshot = await transaction.get(
            db.collection("users").doc(ownerId),
        );
        const entitlement = entitlementForUserData(ownerSnapshot.data() || {});
        const memberIds = Array.isArray(household.memberIds) ?
          household.memberIds.map((id) => safeString(id, 128)).filter(Boolean) :
          [];

        if (memberIds.length >= entitlement.maxAccounts &&
            !memberIds.includes(decoded.uid)) {
          return {
            status: 409,
            body: {
              error: "member-limit",
              maxAccounts: entitlement.maxAccounts,
            },
          };
        }

        const nextMemberIds = memberIds.includes(decoded.uid) ?
          memberIds :
          [...memberIds, decoded.uid];

        transaction.update(inviteRef, {
          status: "accepted",
          updatedAt: FieldValue.serverTimestamp(),
        });
        transaction.update(householdRef, {
          memberIds: nextMemberIds,
          updatedAt: FieldValue.serverTimestamp(),
        });
        transaction.update(userRef, {
          currentHouseholdId: invite.householdId,
        });

        return {
          status: 200,
          body: {
            ok: true,
            householdId: invite.householdId,
            householdName: safeString(household.name, 120) || "Kitchen",
            memberCount: nextMemberIds.length,
          },
        };
      });

      return res.status(result.status).json(result.body);
    },
);

const declinehouseholdinvite = onRequest(
    {
      cors: true,
      region: HOUSEHOLD_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const inviteId = safeString(req.body && req.body.inviteId, 128);
      if (!inviteId) {
        return res.status(400).json({error: "invalid-request"});
      }

      const inviteRef = db.collection("household_invitations").doc(inviteId);
      const snapshot = await inviteRef.get();
      if (!snapshot.exists) {
        return res.status(404).json({error: "invite-not-found"});
      }

      const invite = snapshot.data() || {};
      if (invite.invitedUserId !== decoded.uid) {
        return res.status(403).json({error: "forbidden"});
      }

      await inviteRef.update({
        status: "declined",
        updatedAt: FieldValue.serverTimestamp(),
      });

      return res.status(200).json({ok: true});
    },
);

const cancelhouseholdinvite = onRequest(
    {
      cors: true,
      region: HOUSEHOLD_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const inviteId = safeString(req.body && req.body.inviteId, 128);
      if (!inviteId) {
        return res.status(400).json({error: "invalid-request"});
      }

      const inviteRef = db.collection("household_invitations").doc(inviteId);
      const snapshot = await inviteRef.get();
      if (!snapshot.exists) {
        return res.status(404).json({error: "invite-not-found"});
      }

      const invite = snapshot.data() || {};
      if (invite.inviterId !== decoded.uid) {
        return res.status(403).json({error: "forbidden"});
      }

      await inviteRef.update({
        status: "cancelled",
        updatedAt: FieldValue.serverTimestamp(),
      });

      return res.status(200).json({ok: true});
    },
);

const createhousehold = onRequest(
    {
      cors: true,
      region: HOUSEHOLD_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const rawName = safeString(req.body && req.body.name, 100);
      const name = rawName.trim() || "Secondary Kitchen";

      const userRef = db.collection("users").doc(decoded.uid);
      const ownedQuery = db
          .collection("households")
          .where("ownerId", "==", decoded.uid);
      const [userSnapshot, ownedCountSnapshot] = await Promise.all([
        userRef.get(),
        ownedQuery.count().get(),
      ]);
      if (!userSnapshot.exists) {
        return res.status(404).json({error: "user-not-found"});
      }

      const userData = userSnapshot.data() || {};
      const entitlement = entitlementForUserData(userData);

      if (ownedCountSnapshot.data().count >= entitlement.maxKitchens) {
        return res.status(409).json({
          error: "kitchen-limit",
          maxKitchens: entitlement.maxKitchens,
        });
      }

      const newHouseholdId = `household_${decoded.uid}_${Date.now()}`;
      const inviteCode = crypto.randomBytes(6).toString("hex").toUpperCase();
      const householdRef = db.collection("households").doc(newHouseholdId);

      const batch = db.batch();
      batch.set(householdRef, {
        id: newHouseholdId,
        name,
        ownerId: decoded.uid,
        memberIds: [decoded.uid],
        inviteCode,
        createdAt: FieldValue.serverTimestamp(),
        updatedAt: FieldValue.serverTimestamp(),
      });
      batch.update(userRef, {
        currentHouseholdId: newHouseholdId,
      });

      await batch.commit();

      return res.status(200).json({
        ok: true,
        householdId: newHouseholdId,
        inviteCode,
        name,
      });
    },
);

const switchhousehold = onRequest(
    {
      cors: true,
      region: HOUSEHOLD_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const householdId = safeString(req.body && req.body.householdId, 128);
      if (!householdId) {
        return res.status(400).json({error: "invalid-request"});
      }

      const householdRef = db.collection("households").doc(householdId);
      const householdSnapshot = await householdRef.get();
      if (!householdSnapshot.exists) {
        return res.status(404).json({error: "household-not-found"});
      }

      const household = householdSnapshot.data() || {};
      const memberIds = Array.isArray(household.memberIds) ?
        household.memberIds.map((id) => safeString(id, 128)).filter(Boolean) :
        [];

      const isOwner = household.ownerId === decoded.uid;
      const isMember = memberIds.includes(decoded.uid);
      if (!isOwner && !isMember) {
        return res.status(403).json({error: "forbidden"});
      }

      const userRef = db.collection("users").doc(decoded.uid);
      await userRef.update({
        currentHouseholdId: householdId,
      });

      return res.status(200).json({
        ok: true,
        householdId,
      });
    },
);

const deletehousehold = onRequest(
    {
      cors: true,
      region: HOUSEHOLD_REGION,
      concurrency: 80,
      maxInstances: 20,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const householdId = safeString(req.body && req.body.householdId, 128);
      if (!householdId) {
        return res.status(400).json({error: "invalid-request"});
      }

      const householdRef = db.collection("households").doc(householdId);
      const householdSnapshot = await householdRef.get();
      if (!householdSnapshot.exists) {
        return res.status(404).json({error: "household-not-found"});
      }

      const household = householdSnapshot.data() || {};
      if (household.ownerId !== decoded.uid) {
        return res.status(403).json({error: "forbidden"});
      }

      const userRef = db.collection("users").doc(decoded.uid);
      const [ownedSnapshot, userDoc] = await Promise.all([
        db
            .collection("households")
            .where("ownerId", "==", decoded.uid)
            .select()
            .get(),
        userRef.get(),
      ]);

      if (ownedSnapshot.size <= 1) {
        return res.status(400).json({error: "cannot-delete-sole-kitchen"});
      }

      const remainingOwned = ownedSnapshot.docs
          .map((d) => d.id)
          .filter((id) => id !== householdId);
      const fallbackHouseholdId = remainingOwned.length > 0 ?
          remainingOwned[0] :
          `household_${decoded.uid}`;
      const currentActive = (userDoc.data() || {}).currentHouseholdId;

      const batch = db.batch();
      batch.delete(householdRef);

      if (currentActive === householdId) {
        batch.update(userRef, {
          currentHouseholdId: fallbackHouseholdId,
        });
      }

      await batch.commit();

      return res.status(200).json({
        ok: true,
        fallbackHouseholdId: currentActive === householdId ?
            fallbackHouseholdId :
            null,
      });
    },
);

/**
 * Deletes all documents in a Firestore collection in batches.
 * @param {FirebaseFirestore.CollectionReference} collectionRef
 * @return {Promise<number>}
 */
async function deleteCollectionDocs(collectionRef) {
  const snapshot = await collectionRef.get();
  if (snapshot.empty) return 0;
  const maxBatchSize = 400;
  for (let i = 0; i < snapshot.docs.length; i += maxBatchSize) {
    const chunk = snapshot.docs.slice(i, i + maxBatchSize);
    const batch = db.batch();
    for (const doc of chunk) {
      batch.delete(doc.ref);
    }
    await batch.commit();
  }
  return snapshot.size;
}

const prepareaccountdeletion = onRequest(
    {
      cors: true,
      region: HOUSEHOLD_REGION,
      concurrency: 40,
      maxInstances: 10,
    },
    async (req, res) => {
      if (req.method !== "POST") {
        return res.status(405).json({error: "method-not-allowed"});
      }

      const decoded = await verifyServerAuth(req, true);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const uid = decoded.uid;
      const householdsLeft = [];
      const householdsTransferred = [];
      const householdsDeleted = [];

      const memberHouseholdsSnap = await db
          .collection("households")
          .where("memberIds", "array-contains", uid)
          .get();

      const candidateIds = new Set(memberHouseholdsSnap.docs.map((d) => d.id));
      candidateIds.add(`private_${uid}`);

      for (const householdId of candidateIds) {
        const householdRef = db.collection("households").doc(householdId);
        const outcome = await db.runTransaction(async (transaction) => {
          const snapshot = await transaction.get(householdRef);
          if (!snapshot.exists) {
            return {action: "missing"};
          }
          const data = snapshot.data() || {};
          const memberIds = Array.isArray(data.memberIds) ?
            data.memberIds.map((id) => safeString(id, 128)).filter(Boolean) :
            [];
          const remainingMembers = memberIds.filter((id) => id !== uid);

          if (remainingMembers.length > 0 && !householdId.startsWith("private_")) {
            const updates = {
              memberIds: remainingMembers,
              updatedAt: FieldValue.serverTimestamp(),
            };
            const transferred = safeString(data.ownerId, 128) === uid;
            if (transferred) {
              updates.ownerId = remainingMembers[0];
            }
            transaction.update(householdRef, updates);
            return {action: "left", transferred};
          }

          return {action: "delete"};
        });

        if (outcome.action === "left") {
          householdsLeft.push(householdId);
          if (outcome.transferred) {
            householdsTransferred.push(householdId);
          }
        } else if (outcome.action === "delete") {
          await deleteCollectionDocs(householdRef.collection("pantry_lines"));
          await deleteCollectionDocs(householdRef.collection("pantry_events"));
          const listRef = db.collection("shopping_lists").doc(householdId);
          await deleteCollectionDocs(listRef.collection("items"));
          await listRef.delete();
          await householdRef.delete();
          householdsDeleted.push(householdId);
        }
      }

      // Erase client-immutable user_metrics events and parent doc
      const metricsRef = db.collection("user_metrics").doc(uid);
      await deleteCollectionDocs(metricsRef.collection("events"));
      await metricsRef.delete();

      await db.collection("account_deletion_requests").doc(uid).set({
        uid,
        status: "completed",
        requestedAt: FieldValue.serverTimestamp(),
        completedAt: FieldValue.serverTimestamp(),
        householdsLeft,
        householdsTransferred,
        householdsDeleted,
      }, {merge: true});

      return res.status(200).json({
        ok: true,
        householdsLeft,
        householdsTransferred,
        householdsDeleted,
      });
    },
);

module.exports = {
  invitehouseholdmember,
  removehouseholdmember,
  joinhousehold,
  accepthouseholdinvite,
  declinehouseholdinvite,
  cancelhouseholdinvite,
  createhousehold,
  switchhousehold,
  deletehousehold,
  prepareaccountdeletion,
};

