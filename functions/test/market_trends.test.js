const assert = require("node:assert/strict");
const {describe, it} = require("node:test");
const {
  BASKET_DEFINITIONS,
  computePriceTrend,
  computeSavingsPercent,
  computeMarketBasketAggregate,
} = require("../src/market_trends");

describe("Market Trends & Commodity Basket Aggregation", () => {
  describe("computePriceTrend", () => {
    it("identifies rising price trend when lastPrice exceeds average by > 5%", () => {
      // 10000 avg, 11000 last (+10%)
      const result = computePriceTrend(10000, 11000);
      assert.equal(result.trend, "rising");
      assert.equal(result.deltaPercent, 10.0);
    });

    it("identifies falling price trend when lastPrice drops by > 5%", () => {
      // 10000 avg, 9000 last (-10%)
      const result = computePriceTrend(10000, 9000);
      assert.equal(result.trend, "falling");
      assert.equal(result.deltaPercent, -10.0);
    });

    it("identifies stable trend when delta is within +/- 5%", () => {
      // 10000 avg, 10200 last (+2%)
      const result = computePriceTrend(10000, 10200);
      assert.equal(result.trend, "stable");
      assert.equal(result.deltaPercent, 2.0);
    });

    it("handles zero or missing prices safely", () => {
      const result = computePriceTrend(0, 0);
      assert.equal(result.trend, "stable");
      assert.equal(result.deltaPercent, 0);
    });
  });

  describe("computeSavingsPercent", () => {
    it("calculates positive savings percentage accurately", () => {
      // Supermarket: 100,000, Traditional Market: 80,000 -> 20% savings
      const savings = computeSavingsPercent(100000, 80000);
      assert.equal(savings, 20.0);
    });

    it("returns 0 if baseline cost is invalid", () => {
      assert.equal(computeSavingsPercent(0, 50000), 0);
    });
  });

  describe("computeMarketBasketAggregate", () => {
    const mockIndices = [
      {
        ingredientId: "rice",
        averagePrice: 14000,
        minPrice: 13000,
        maxPrice: 15000,
        lastPrice: 14500,
        sampleCount: 5,
        storeType: "unknown",
      },
      {
        ingredientId: "rice",
        averagePrice: 13000,
        minPrice: 12500,
        maxPrice: 13500,
        lastPrice: 13000,
        sampleCount: 3,
        storeType: "traditional_market",
      },
      {
        ingredientId: "rice",
        averagePrice: 15500,
        minPrice: 15000,
        maxPrice: 16000,
        lastPrice: 15500,
        sampleCount: 4,
        storeType: "supermarket",
      },
      {
        ingredientId: "cooking_oil",
        averagePrice: 18000,
        minPrice: 16000,
        maxPrice: 20000,
        lastPrice: 17500,
        sampleCount: 6,
        storeType: "unknown",
      },
      {
        ingredientId: "cooking_oil",
        averagePrice: 16500,
        minPrice: 15500,
        maxPrice: 17000,
        lastPrice: 16500,
        sampleCount: 3,
        storeType: "traditional_market",
      },
      {
        ingredientId: "cooking_oil",
        averagePrice: 19500,
        minPrice: 19000,
        maxPrice: 20000,
        lastPrice: 19500,
        sampleCount: 4,
        storeType: "supermarket",
      },
      {
        ingredientId: "sugar",
        averagePrice: 17000,
        minPrice: 16000,
        maxPrice: 18000,
        lastPrice: 17000,
        sampleCount: 4,
        storeType: "unknown",
      },
    ];

    it("aggregates commodity costs with baseline quantities and validates k-anonymity", () => {
      const aggregate = computeMarketBasketAggregate(
          BASKET_DEFINITIONS.sembako,
          mockIndices,
          {region: "indonesia", city: "bandung", currency: "IDR"},
      );

      assert.equal(aggregate.basketId, "sembako");
      assert.equal(aggregate.region, "indonesia");
      assert.equal(aggregate.city, "bandung");
      assert.equal(aggregate.coveredItemCount, 3);

      // Rice: 14,000 * 5 = 70,000
      // Oil: 18,000 * 2 = 36,000
      // Sugar: 17,000 * 1 = 17,000
      // Total: 123,000
      assert.equal(aggregate.basketCost, 123000);

      // K-anonymity: every covered commodity has sampleCount >= 3 (rice: 5, oil: 6, sugar: 4)
      assert.equal(aggregate.kAnonymityMet, true);

      // Store comparison
      assert.ok(aggregate.storeComparison.traditional_market);
      assert.ok(aggregate.storeComparison.supermarket);

      // Supermarket rice (15,500 * 5) + oil (19,500 * 2) = 77,500 + 39,000 = 116,500
      // Traditional rice (13,000 * 5) + oil (16,500 * 2) = 65,000 + 33,000 = 98,000
      // Savings = (116,500 - 98,000) / 116,500 ~ 15.9%
      assert.equal(aggregate.storeComparison.traditional_market.basketCost, 98000);
      assert.equal(aggregate.storeComparison.supermarket.basketCost, 116500);
      assert.ok(aggregate.storeComparison.traditional_market.savingsVsSupermarketPercent > 15);
    });

    it("flags kAnonymityMet as false when any commodity has under MIN_K_ANONYMITY samples", () => {
      const sparseIndices = [
        {
          ingredientId: "rice",
          averagePrice: 14000,
          sampleCount: 1, // Under MIN_K_ANONYMITY (3)
        },
      ];

      const aggregate = computeMarketBasketAggregate(
          BASKET_DEFINITIONS.sembako,
          sparseIndices,
      );

      assert.equal(aggregate.kAnonymityMet, false);
      assert.equal(aggregate.commodities[0].kAnonymityMet, false);
    });
  });
});
