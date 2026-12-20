const assert = require("node:assert/strict");
const {describe, it} = require("node:test");
const {
  candidatePriceIndexDocTargets,
  candidatePriceIndexDocIds,
  locationKey,
  priceIndexDocId,
  normalizePriceContribution,
  moderatePriceContribution,
  nextPriceAggregate,
  toBaseUnitFactor,
  normalizeUnitFamily,
  canonicalBaseUnit,
} = require("../price_intelligence");

describe("Price Intelligence & Hyperlocal Resolution Engine", () => {
  describe("locationKey and priceIndexDocId helpers", () => {
    it("formats locationKey with venue and storeType", () => {
      const key = locationKey({
        region: "id_dki_jakarta",
        city: "south_jakarta",
        venueId: "pasar_minggu",
        storeType: "traditional_market",
      });
      assert.equal(key, "id_dki_jakarta_south_jakarta_pasar_minggu_traditional_market");
    });

    it("formats legacy and regionFirst priceIndexDocId", () => {
      const legacyId = priceIndexDocId({
        ingredientId: "shallot",
        region: "id_dki_jakarta",
        city: "south_jakarta",
        storeType: "traditional_market",
      });
      assert.equal(legacyId, "shallot_id_dki_jakarta_south_jakarta_traditional_market");

      const regionFirstId = priceIndexDocId({
        ingredientId: "shallot",
        region: "id_dki_jakarta",
        city: "south_jakarta",
        venueId: "pasar_minggu",
        regionFirst: true,
      });
      assert.equal(regionFirstId, "id_dki_jakarta_south_jakarta_pasar_minggu_shallot");
    });
  });

  describe("candidatePriceIndexDocTargets & candidatePriceIndexDocIds", () => {
    it("generates 4-tier Region-First hierarchy with venue, storeType, city, and province", () => {
      const targets = candidatePriceIndexDocTargets({
        ingredientId: "shallot",
        region: "id_dki_jakarta",
        city: "south_jakarta",
        venueId: "pasar_minggu",
        storeType: "traditional_market",
      });

      const ids = targets.map((t) => t.id);

      // 1. Region-First Venue
      assert.equal(ids[0], "id_dki_jakarta_south_jakarta_pasar_minggu_shallot");
      assert.equal(targets[0].tier, "venue");
      assert.equal(targets[0].includeVenue, true);
      assert.equal(targets[0].includeCity, true);

      // 2. Region-First City + StoreType
      assert.equal(ids[1], "id_dki_jakarta_south_jakarta_traditional_market_shallot");
      assert.equal(targets[1].tier, "city_store_type");

      // 3. Region-First City Benchmark
      assert.equal(ids[2], "id_dki_jakarta_south_jakarta_shallot");
      assert.equal(targets[2].tier, "city");

      // 4. Region-First Provincial Baseline
      assert.equal(ids[3], "id_dki_jakarta_shallot");
      assert.equal(targets[3].tier, "region");

      // 5. Legacy Item-First Fallbacks
      assert.ok(ids.includes("shallot_id_dki_jakarta_south_jakarta_traditional_market"));
      assert.ok(ids.includes("shallot_id_dki_jakarta_south_jakarta"));
      assert.ok(ids.includes("shallot_id_dki_jakarta_traditional_market"));
      assert.ok(ids.includes("shallot_id_dki_jakarta"));
    });

    it("generates correct IDs when venueId is omitted (non-venue user)", () => {
      const ids = candidatePriceIndexDocIds({
        ingredientId: "shallot",
        region: "id_dki_jakarta",
        city: "south_jakarta",
        storeType: "traditional_market",
      });

      assert.equal(ids[0], "id_dki_jakarta_south_jakarta_traditional_market_shallot");
      assert.equal(ids[1], "id_dki_jakarta_south_jakarta_shallot");
      assert.equal(ids[2], "id_dki_jakarta_shallot");
    });

    it("handles provincial-only query gracefully", () => {
      const ids = candidatePriceIndexDocIds({
        ingredientId: "shallot",
        region: "id_dki_jakarta",
      });

      assert.equal(ids[0], "id_dki_jakarta_shallot");
      assert.equal(ids[1], "shallot_id_dki_jakarta");
    });
  });

  describe("Unit normalization & canonical conversion", () => {
    it("converts grams to kg with base factor 0.001", () => {
      assert.equal(normalizeUnitFamily("gram"), "mass");
      assert.equal(canonicalBaseUnit("mass"), "kg");
      assert.equal(toBaseUnitFactor("g"), 0.001);
      assert.equal(toBaseUnitFactor("gram"), 0.001);
    });

    it("converts milliliters to liters with base factor 0.001", () => {
      assert.equal(normalizeUnitFamily("ml"), "volume");
      assert.equal(canonicalBaseUnit("volume"), "l");
      assert.equal(toBaseUnitFactor("ml"), 0.001);
    });

    it("normalizes contribution with raw grams to price per kg", () => {
      const contribution = normalizePriceContribution({
        ingredientId: "shallot",
        ingredient: "Bawang Merah",
        region: "id_dki_jakarta",
        city: "south_jakarta",
        venueId: "pasar_minggu",
        venueName: "Pasar Minggu",
        price: 8000,
        quantity: 250,
        unit: "g",
        currency: "IDR",
        userId: "user_123",
        sourceKind: "receipt",
      });

      // 250g for Rp 8.000 -> baseQuantity = 0.25 kg, baseUnitPrice = Rp 32.000 / kg
      assert.equal(contribution.baseUnit, "kg");
      assert.equal(contribution.baseQuantity, 0.25);
      assert.equal(contribution.baseUnitPrice, 32000);
      assert.equal(contribution.isVerifiedReceipt, true);
      assert.equal(contribution.venueId, "pasar_minggu");
    });
  });

  describe("Bayesian / EMA source-weighted recalibration (nextPriceAggregate)", () => {
    it("applies alpha = 0.40 for verified receipt scans", () => {
      const current = {
        averagePrice: 30000,
        sampleCount: 5,
        minPrice: 28000,
        maxPrice: 32000,
      };

      const receiptContribution = {
        ingredientId: "shallot",
        ingredient: "Bawang Merah",
        region: "id_dki_jakarta",
        city: "south_jakarta",
        baseUnitPrice: 40000,
        baseUnit: "kg",
        currency: "IDR",
        isVerifiedReceipt: true,
      };

      const next = nextPriceAggregate(current, receiptContribution, {
        includeCity: true,
      });

      // Expected EMA: 0.40 * 40,000 + 0.60 * 30,000 = 16,000 + 18,000 = 34,000
      assert.equal(next.averagePrice, 34000);
      assert.equal(next.sampleCount, 6);
      assert.equal(next.provenanceSource, "verified_receipt_scan");
      assert.equal(next.provenanceKind, "receipt_verified");
      assert.equal(next.minPrice, 28000);
      assert.equal(next.maxPrice, 40000);
    });

    it("applies alpha = 0.15 for manual 1-tap edits", () => {
      const current = {
        averagePrice: 30000,
        sampleCount: 5,
        minPrice: 28000,
        maxPrice: 32000,
      };

      const manualContribution = {
        ingredientId: "shallot",
        ingredient: "Bawang Merah",
        region: "id_dki_jakarta",
        city: "south_jakarta",
        baseUnitPrice: 40000,
        baseUnit: "kg",
        currency: "IDR",
        contributionType: "manual_edit",
        isVerifiedReceipt: false,
      };

      const next = nextPriceAggregate(current, manualContribution, {
        includeCity: true,
      });

      // Expected EMA: 0.15 * 40,000 + 0.85 * 30,000 = 6,000 + 25,500 = 31,500
      assert.equal(next.averagePrice, 31500);
      assert.equal(next.sampleCount, 6);
      assert.equal(next.provenanceSource, "community_price_contribution");
      assert.equal(next.provenanceKind, "user_confirmed");
    });

    it("initializes price directly when aggregate has 0 samples", () => {
      const contribution = {
        ingredientId: "shallot",
        ingredient: "Bawang Merah",
        region: "id_dki_jakarta",
        baseUnitPrice: 33000,
        baseUnit: "kg",
        currency: "IDR",
        isVerifiedReceipt: true,
      };

      const next = nextPriceAggregate(null, contribution);
      assert.equal(next.averagePrice, 33000);
      assert.equal(next.sampleCount, 1);
    });
  });

  describe("Anti-poisoning outlier rejection (moderatePriceContribution)", () => {
    it("rejects prices deviating > 4.0x from established index", () => {
      const existing = {
        averagePrice: 30000,
        sampleCount: 5,
        currency: "IDR",
      };

      const outlierHigh = {
        ingredientId: "shallot",
        ingredient: "Bawang Merah",
        userId: "user_123",
        price: 150000,
        baseUnitPrice: 150000, // 5x average
        currency: "IDR",
      };

      const decision = moderatePriceContribution(outlierHigh, {
        existingIndex: existing,
      });

      assert.equal(decision.status, "pending");
      assert.equal(decision.reason, "outlier_review");
      assert.equal(decision.indexable, false);
    });

    it("rejects prices deviating < 0.25x from established index", () => {
      const existing = {
        averagePrice: 30000,
        sampleCount: 5,
        currency: "IDR",
      };

      const outlierLow = {
        ingredientId: "shallot",
        ingredient: "Bawang Merah",
        userId: "user_123",
        price: 5000,
        baseUnitPrice: 5000, // 0.16x average (< 0.25x)
        currency: "IDR",
      };

      const decision = moderatePriceContribution(outlierLow, {
        existingIndex: existing,
      });

      assert.equal(decision.status, "pending");
      assert.equal(decision.reason, "outlier_review");
      assert.equal(decision.indexable, false);
    });

    it("accepts prices within reasonable bounds (0.25x to 4.0x)", () => {
      const existing = {
        averagePrice: 30000,
        sampleCount: 5,
        currency: "IDR",
      };

      const validContribution = {
        ingredientId: "shallot",
        ingredient: "Bawang Merah",
        userId: "user_123",
        price: 36000,
        baseUnitPrice: 36000, // 1.2x average
        currency: "IDR",
      };

      const decision = moderatePriceContribution(validContribution, {
        existingIndex: existing,
      });

      assert.equal(decision.status, "accepted");
      assert.equal(decision.indexable, true);
    });
  });

  describe("Wave 2 unit, storeType, and canonical price normalization fixes", () => {
    it("recomputes baseUnitPrice when client baseUnit does not match canonical kg/l", () => {
      const normalized = normalizePriceContribution({
        ingredientId: "beef",
        ingredient: "Daging Sapi",
        price: 60000,
        quantity: 500,
        unit: "g",
        unitFamily: "mass",
        baseUnit: "g",
        baseQuantity: 500,
        baseUnitPrice: 120,
        currency: "IDR",
      });
      assert.equal(normalized.baseUnit, "kg");
      assert.equal(normalized.baseQuantity, 0.5);
      assert.equal(normalized.baseUnitPrice, 120000);
    });

    it("supports gr, fl_oz, and classifies minimarket distinctly from traditional_market", () => {
      assert.equal(normalizeUnitFamily("gr"), "mass");
      assert.equal(toBaseUnitFactor("gr"), 0.001);
      assert.equal(normalizeUnitFamily("fl_oz"), "volume");
      assert.ok(Math.abs(toBaseUnitFactor("fl_oz") - 0.0295735) < 1e-6);

      const mini = normalizePriceContribution({
        ingredientId: "milk",
        ingredient: "Milk",
        price: 20000,
        quantity: 1,
        unit: "l",
        storeType: "minimarket",
        currency: "IDR",
      });
      assert.equal(mini.storeType, "minimarket");
    });
  });
});
