const fs = require('fs');
const path = require('path');

const jsonPath = path.join(__dirname, '..', '..', 'exports', 'retail_market_prices.json');
const csvPath = path.join(__dirname, '..', '..', 'exports', 'retail_market_prices.csv');

const raw = fs.readFileSync(jsonPath, 'utf8');
const items = JSON.parse(raw);

// Update Bimoli 2L with verified live Klik Indomaret price
const bimoli = items.find(i => i.barcode === '8999999014124');
if (bimoli) {
  bimoli.indomaretPrice = 42800; // Verified live from Klik Indomaret Jakarta (Regular Price)
  bimoli.lastVerifiedSource = 'Klik Indomaret (Live Web)';
  
  // Recalculate price spread
  const prices = [
    { store: 'Indomaret', price: bimoli.indomaretPrice },
    { store: 'Alfamart', price: bimoli.alfamartPrice },
    { store: 'Super Indo', price: bimoli.superindoPrice },
    { store: 'Pasar Tradisional', price: bimoli.traditionalPrice }
  ].filter(p => p.price != null);

  prices.sort((a, b) => a.price - b.price);
  bimoli.cheapestStore = prices[0].store;
  bimoli.cheapestPrice = prices[0].price;
  bimoli.highestPrice = prices[prices.length - 1].price;
  bimoli.maxSpreadPercent = parseFloat(
    (((bimoli.highestPrice - bimoli.cheapestPrice) / bimoli.highestPrice) * 100).toFixed(1)
  );
  bimoli.lastUpdated = new Date().toISOString();
}

// Write updated JSON
fs.writeFileSync(jsonPath, JSON.stringify(items, null, 2), 'utf8');

// Write updated CSV
const csvHeaders = [
  'Barcode (EAN-13)',
  'Product SKU Name',
  'Brand',
  'Category',
  'Unit',
  'Brand Tier',
  'Indomaret (Rp)',
  'Alfamart (Rp)',
  'Super Indo (Rp)',
  'Pasar Tradisional (Rp)',
  'Cheapest Store',
  'Cheapest Price (Rp)',
  'Max Spread (%)',
  'Smart Trade-Down Target'
];

const csvRows = items.map((item) => [
  `"${item.barcode}"`,
  `"${item.name.replace(/"/g, '""')}"`,
  `"${item.brand}"`,
  `"${item.category}"`,
  `"${item.unit}"`,
  `"${item.brandTier}"`,
  item.indomaretPrice ?? '',
  item.alfamartPrice ?? '',
  item.superindoPrice ?? '',
  item.traditionalPrice ?? '',
  `"${item.cheapestStore}"`,
  item.cheapestPrice ?? '',
  item.maxSpreadPercent,
  `"${(item.tradeDownTarget || '-').replace(/"/g, '""')}"`
]);

const csvContent = [csvHeaders.join(','), ...csvRows.map((r) => r.join(','))].join('\r\n');
fs.writeFileSync(csvPath, csvContent, 'utf8');

console.log('Successfully updated Bimoli live verified price to Rp 42.800 across JSON and CSV!');
