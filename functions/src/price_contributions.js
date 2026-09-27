const {onDocumentCreated} = require("firebase-functions/v2/firestore");
const {
  db,
  FieldValue,
  safeString,
  normalizedIdPart,
  createPendingRewardEvent,
} = require("./config");
const {
  dayId: priceDayId,
  moderatePriceContribution,
  nextPriceAggregate,
  normalizePriceContribution,
} = require("../price_intelligence");

/**
 * @param {Object} params Price contribution location parts.
 * @return {string}
 */
function ingredientPriceDocId({ingredientId, region, city}) {
  const base = [
    normalizedIdPart(ingredientId),
    normalizedIdPart(region),
  ].filter(Boolean);

  const cleanCity = normalizedIdPart(city);
  if (cleanCity) base.push(cleanCity);

  return base.join("_");
}

const onProductMappingContributionCreated = onDocumentCreated(
    "product_mapping_contributions/{contributionId}",
    async (event) => {
      const data = event.data && event.data.data();
      if (!data) return;

      const productId = normalizedIdPart(data.productId || data.name);
      const name = safeString(data.name, 160).toLowerCase();
      const ingredientId = normalizedIdPart(data.ingredientId);
      const userId = safeString(data.userId, 128);

      if (!productId || !name || !ingredientId || !userId) {
        await event.data.ref.set({
          status: "rejected",
          moderationReason: "invalid_payload",
          reviewedAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});
        return;
      }

      const contributionRef = event.data.ref;
      const productRef = db.collection("products").doc(productId);
      const agreementQuery = db.collection("product_mapping_contributions")
          .where("productId", "==", productId)
          .where("ingredientId", "==", ingredientId)
          .limit(25);

      const result = await db.runTransaction(async (transaction) => {
        const agreementSnapshot = await transaction.get(agreementQuery);
        const contributorIds = new Set();
        agreementSnapshot.docs.forEach((doc) => {
          const contribution = doc.data() || {};
          const contributionUserId = safeString(contribution.userId, 128);
          if (contributionUserId) contributorIds.add(contributionUserId);
        });
        contributorIds.add(userId);

        const contributorCount = contributorIds.size;
        const status = contributorCount >= 2 ? "accepted" : "pending";
        const moderationReason = status === "accepted" ?
          "community_confirmed" :
          "needs_independent_confirmation";

        transaction.set(contributionRef, {
          productId,
          name,
          ingredientId,
          status,
          moderationReason,
          contributorCount,
          reviewedAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});

        if (status !== "accepted") {
          return {status, contributorCount};
        }

        transaction.set(productRef, {
          name,
          ingredientId,
          aliases: FieldValue.arrayUnion(name),
          contributorCount,
          provenanceSource: "product_mapping_contribution",
          provenanceKind: "community_confirmed",
          moderationStatus: "accepted",
          trustLevel: contributorCount >= 5 ? "trusted" : "growing",
          generated: false,
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});
        return {status, contributorCount};
      });

      if (result.status !== "accepted") return;

      await createPendingRewardEvent({
        userId,
        type: "product_mapping",
        sourceId: event.params.contributionId,
        points: 25,
        metadata: {
          productId,
          ingredientId,
          trustLevel: result.contributorCount >= 5 ? "trusted" : "growing",
          moderationStatus: "accepted",
        },
      });
    },
);

const onIngredientPriceContributionCreated = onDocumentCreated(
    "ingredient_price_contributions/{contributionId}",
    async (event) => {
      const data = event.data && event.data.data();
      if (!data) return;

      const contribution = normalizePriceContribution(data);
      const contributionRef = event.data.ref;
      const dailyRef = db.collection("price_contribution_user_daily").doc(
          [
            contribution.userId,
            priceDayId(new Date()),
          ].filter(Boolean).join("_"),
      );
      const fingerprintRef = db
          .collection("price_contribution_fingerprints")
          .doc(contribution.fingerprint || event.params.contributionId);
      const indexTargets = contribution.indexTargets || [];
      const indexRefs = indexTargets.map((target) =>
        db.collection("ingredient_price_index").doc(target.id),
      );
      const legacyDocId = ingredientPriceDocId({
        ingredientId: contribution.ingredientId,
        region: contribution.region,
        city: contribution.city,
      });
      const legacyRef = db.collection("ingredient_prices").doc(legacyDocId);

      const result = await db.runTransaction(async (transaction) => {
        const dailySnapshot = await transaction.get(dailyRef);
        const fingerprintSnapshot = await transaction.get(fingerprintRef);
        const indexSnapshots = [];
        for (const ref of indexRefs) {
          indexSnapshots.push(await transaction.get(ref));
        }
        const legacySnapshot = await transaction.get(legacyRef);

        const existingForModeration = indexSnapshots
            .filter((snapshot) => snapshot.exists)
            .map((snapshot) => snapshot.data() || {})
            .sort((a, b) =>
              Number(b.sampleCount || 0) - Number(a.sampleCount || 0),
            )[0] || null;
        const daily = dailySnapshot.exists ? dailySnapshot.data() || {} : {};
        const decision = moderatePriceContribution(contribution, {
          dailyCount: Number(daily.count || 0),
          duplicate: fingerprintSnapshot.exists,
          existingIndex: existingForModeration,
        });

        transaction.set(contributionRef, {
          status: decision.status,
          moderationReason: decision.reason,
          normalizedPrice: contribution.baseUnitPrice || contribution.price,
          normalizedUnit: contribution.baseUnit || contribution.unit,
          baseUnit: contribution.baseUnit,
          baseUnitPrice: contribution.baseUnitPrice,
          baseQuantity: contribution.baseQuantity,
          unitFamily: contribution.unitFamily,
          regionKey: contribution.regionKey,
          cityKey: contribution.cityKey,
          storeType: contribution.storeType,
          fingerprint: contribution.fingerprint,
          indexDocIds: contribution.indexDocIds,
          reviewedAt: FieldValue.serverTimestamp(),
          updatedAt: FieldValue.serverTimestamp(),
        }, {merge: true});

        if (decision.reason !== "invalid_payload") {
          transaction.set(dailyRef, {
            userId: contribution.userId,
            dayId: contribution.dayId,
            count: FieldValue.increment(1),
            updatedAt: FieldValue.serverTimestamp(),
          }, {merge: true});
        }

        if (
          decision.reason !== "invalid_payload" &&
          decision.reason !== "duplicate_submission"
        ) {
          transaction.set(fingerprintRef, {
            contributionId: event.params.contributionId,
            userId: contribution.userId,
            ingredientId: contribution.ingredientId,
            createdAt: FieldValue.serverTimestamp(),
          }, {merge: false});
        }

        if (!decision.indexable) {
          return decision;
        }

        for (let i = 0; i < indexRefs.length; i++) {
          const current = indexSnapshots[i].exists ?
            indexSnapshots[i].data() || {} :
            {};
          const aggregate = nextPriceAggregate(
              current,
              contribution,
              indexTargets[i],
          );
          const payload = {
            ...aggregate,
            updatedAt: FieldValue.serverTimestamp(),
            lastContributionId: event.params.contributionId,
          };
          transaction.set(indexRefs[i], payload, {merge: true});
        }

        if (indexRefs.length > 0) {
          const legacyCurrent = legacySnapshot.exists ?
            legacySnapshot.data() || {} :
            {};
          const legacyAggregate = nextPriceAggregate(
              legacyCurrent,
              contribution,
              {
                includeCity: Boolean(contribution.cityKey),
                includeStoreType: false,
              },
          );
          transaction.set(legacyRef, {
            ...legacyAggregate,
            updatedAt: FieldValue.serverTimestamp(),
            lastContributionId: event.params.contributionId,
            // Keep the previous recipe cost cache shape available.
            price: legacyAggregate.averagePrice,
          }, {merge: true});
        }

        return decision;
      });

      if (result.status === "accepted") {
        await createPendingRewardEvent({
          userId: contribution.userId,
          type: "ingredient_price",
          sourceId: event.params.contributionId,
          points: 10,
          metadata: {
            ingredientId: contribution.ingredientId,
            region: contribution.region,
            city: contribution.city,
            storeType: contribution.storeType,
          },
        });
      }
    },
);

module.exports = {
  onProductMappingContributionCreated,
  onIngredientPriceContributionCreated,
};
