const {onRequest} = require("firebase-functions/v2/https");
const {
  db,
  FieldValue,
  HOUSEHOLD_REGION,
  safeString,
  entitlementForUserData,
  verifyRequestUser,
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

      const decoded = await verifyRequestUser(req);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const householdId = safeString(req.body && req.body.householdId, 128);
      const invitedUserId = safeString(req.body && req.body.userId, 128);
      if (!householdId || !invitedUserId) {
        return res.status(400).json({error: "invalid-request"});
      }

      const householdRef = db.collection("households").doc(householdId);
      const invitedUserRef = db.collection("users").doc(invitedUserId);

      const result = await db.runTransaction(async (transaction) => {
        const householdSnapshot = await transaction.get(householdRef);
        const invitedSnapshot = await transaction.get(invitedUserRef);
        if (!householdSnapshot.exists || !invitedSnapshot.exists) {
          return {status: 404, body: {error: "not-found"}};
        }

        const household = householdSnapshot.data() || {};
        const ownerId = safeString(household.ownerId, 128);
        if (ownerId !== decoded.uid) {
          return {status: 403, body: {error: "forbidden"}};
        }

        const ownerSnapshot = await transaction.get(
            db.collection("users").doc(ownerId),
        );
        const entitlement = entitlementForUserData(ownerSnapshot.data() || {});
        const memberIds = Array.isArray(household.memberIds) ?
          household.memberIds.map((id) => safeString(id, 128)).filter(Boolean) :
          [];
        const nextMemberIds = memberIds.includes(invitedUserId) ?
          memberIds :
          [...memberIds, invitedUserId];

        if (nextMemberIds.length > entitlement.maxAccounts) {
          return {
            status: 409,
            body: {
              error: "member-limit",
              maxAccounts: entitlement.maxAccounts,
            },
          };
        }

        transaction.update(householdRef, {
          memberIds: nextMemberIds,
          updatedAt: FieldValue.serverTimestamp(),
        });
        transaction.update(invitedUserRef, {
          currentHouseholdId: householdId,
        });

        return {
          status: 200,
          body: {
            ok: true,
            memberCount: nextMemberIds.length,
            maxAccounts: entitlement.maxAccounts,
          },
        };
      });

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

      const decoded = await verifyRequestUser(req);
      if (!decoded) {
        return res.status(401).json({error: "unauthenticated"});
      }

      const householdId = safeString(req.body && req.body.householdId, 128);
      const memberId = safeString(req.body && req.body.userId, 128);
      if (!householdId || !memberId || memberId === decoded.uid) {
        return res.status(400).json({error: "invalid-request"});
      }

      const householdRef = db.collection("households").doc(householdId);
      const memberRef = db.collection("users").doc(memberId);

      const result = await db.runTransaction(async (transaction) => {
        const householdSnapshot = await transaction.get(householdRef);
        const memberSnapshot = await transaction.get(memberRef);
        if (!householdSnapshot.exists || !memberSnapshot.exists) {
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

module.exports = {
  invitehouseholdmember,
  removehouseholdmember,
};
