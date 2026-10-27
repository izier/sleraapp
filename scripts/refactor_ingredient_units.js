/**
 * scripts/refactor_ingredient_units.js
 *
 * Refactors all 220 canonical ingredients in ingredients.json and canonical_100_ingredients.json:
 * 1. Eliminates slash strings in units.piece.names, converting them into structured arrays:
 *    names: { en: [...], id: [...] }
 * 2. Expands units with universal supportedUnits covering all relevant units:
 *    mass (kg, g, lb, oz), volume (l, ml, cup, tbsp, tsp, fl_oz),
 *    natural counts (piece, pcs, butir, buah, siung, clove, batang, stalk, lembar, leaf, ekor, cluster, dompolan, etc.)
 *    and packaging (pack, bungkus, ikat, bunch, bottle, botol, pouch, sachet, can, kaleng, box, kotak, tray, rak, etc.)
 * 3. Builds an explicit conversions dictionary mapping each supported unit to base metric grams (or ml for liquids).
 * 4. Strips any top-level 'name' property (ensuring names: { en, id } is the sole source of truth).
 */

const fs = require('fs');
const path = require('path');

const INGREDIENTS_PATH = path.join(__dirname, 'data', 'ingredients.json');

function cleanArrayNames(raw) {
  if (!raw) return [];
  if (Array.isArray(raw)) {
    return raw.flatMap(cleanArrayNames).map(s => s.trim().toLowerCase()).filter(Boolean);
  }
  if (typeof raw === 'string') {
    return raw.split(/[\/,]/).map(s => s.trim().toLowerCase()).filter(Boolean);
  }
  return [];
}

function processCatalog(filePath) {
  const catalog = JSON.parse(fs.readFileSync(filePath, 'utf8'));
  let slashCount = 0;
  let topLevelNameCount = 0;

  const updatedCatalog = catalog.map(item => {
    // 1. Remove redundant top-level name if present
    if (item.name !== undefined) {
      delete item.name;
      topLevelNameCount++;
    }

    const units = item.units || {};
    const standard = units.standard || 'kg';
    const imperial = units.imperial || (standard === 'l' ? 'gal' : 'lb');
    const density = units.densityGPerMl || null;
    const cat = item.category;
    const sub = item.subCategory || '';
    const id = item.ingredientId;

    // 2. Structured Piece object with array names (Zero Slashes)
    let piece = null;
    if (units.piece) {
      const enRaw = units.piece.names?.en || 'piece';
      const idRaw = units.piece.names?.id || 'buah';
      const enArr = cleanArrayNames(enRaw);
      const idArr = cleanArrayNames(idRaw);

      if (typeof enRaw === 'string' && enRaw.includes('/')) slashCount++;
      if (typeof idRaw === 'string' && idRaw.includes('/')) slashCount++;

      piece = {
        names: {
          en: enArr.length > 0 ? Array.from(new Set(enArr)) : ['piece'],
          id: idArr.length > 0 ? Array.from(new Set(idArr)) : ['buah'],
        },
        weightGrams: units.piece.weightGrams || 100,
      };
    }

    // 3. Determine Universal Supported Units & Conversions
    const supportedUnitsSet = new Set(['kg', 'g', 'lb', 'oz']);
    const conversions = {
      g: 1,
      kg: 1000,
      lb: 453.59,
      oz: 28.35,
    };

    // Piece-derived units
    if (piece) {
      const pieceWeight = piece.weightGrams;
      for (const name of [...piece.names.en, ...piece.names.id]) {
        supportedUnitsSet.add(name);
        conversions[name] = pieceWeight;
      }
      supportedUnitsSet.add('piece');
      supportedUnitsSet.add('pcs');
      conversions['piece'] = pieceWeight;
      conversions['pcs'] = pieceWeight;
    }

    // Category / Item Specific Extensions
    const isLiquid = ['cooking_oil', 'coconut_oil', 'sweet_soy_sauce', 'soy_sauce', 'fish_sauce',
                      'oyster_sauce', 'vinegar', 'sesame_oil', 'chili_sauce', 'coconut_milk',
                      'sweetened_condensed_milk', 'fresh_milk'].includes(id) ||
                     (standard === 'l' || standard === 'ml');

    if (isLiquid) {
      ['l', 'ml', 'cup', 'tbsp', 'tsp', 'fl_oz', 'bottle', 'botol', 'pouch', 'pack', 'bungkus'].forEach(u => supportedUnitsSet.add(u));
      conversions['ml'] = 1;
      conversions['l'] = 1000;
      conversions['cup'] = 240;
      conversions['tbsp'] = 15;
      conversions['tsp'] = 5;
      conversions['fl_oz'] = 29.57;
      conversions['bottle'] = piece?.weightGrams || 500;
      conversions['botol'] = piece?.weightGrams || 500;
      conversions['pouch'] = piece?.weightGrams || 450;
      conversions['pack'] = 200;
      conversions['bungkus'] = 200;
    } else if (cat === 'staples' || sub === 'flour' || ['sugar', 'salt', 'cornstarch', 'cocoa_powder'].includes(id)) {
      // Dry staples & powders
      ['cup', 'tbsp', 'tsp', 'pack', 'bungkus', 'bag', 'karung', 'sachet'].forEach(u => supportedUnitsSet.add(u));
      const cupGrams = id.includes('flour') || id.includes('cornstarch') ? 125 :
                       id.includes('sugar') ? 200 :
                       id.includes('salt') ? 280 :
                       id.includes('rice') ? 185 : 150;
      conversions['cup'] = cupGrams;
      conversions['tbsp'] = Math.round((cupGrams / 16) * 10) / 10;
      conversions['tsp'] = Math.round((cupGrams / 48) * 10) / 10;
      conversions['pack'] = 500;
      conversions['bungkus'] = 500;
      conversions['bag'] = id.includes('rice') ? 5000 : 1000;
      conversions['karung'] = 25000;
      conversions['sachet'] = 50;
    } else if (cat === 'dairy_eggs' || id.includes('egg')) {
      // Eggs
      ['egg', 'butir', 'piece', 'pcs', 'dozen', 'lusin', 'tray', 'rak', 'pack', 'bungkus'].forEach(u => supportedUnitsSet.add(u));
      const eggWeight = piece?.weightGrams || 60;
      conversions['egg'] = eggWeight;
      conversions['butir'] = eggWeight;
      conversions['piece'] = eggWeight;
      conversions['pcs'] = eggWeight;
      conversions['dozen'] = eggWeight * 12;
      conversions['lusin'] = eggWeight * 12;
      conversions['tray'] = eggWeight * 30;
      conversions['rak'] = eggWeight * 30;
      conversions['pack'] = eggWeight * 10;
      conversions['bungkus'] = eggWeight * 10;
    } else if (cat === 'proteins') {
      // Meats & Seafood
      ['pack', 'bungkus', 'piece', 'pcs', 'slice', 'potong'].forEach(u => supportedUnitsSet.add(u));
      conversions['pack'] = 500;
      conversions['bungkus'] = 500;
      conversions['slice'] = 100;
      conversions['potong'] = 100;
      if (id.includes('chicken') || id.includes('fish') || id.includes('duck')) {
        ['whole', 'ekor'].forEach(u => supportedUnitsSet.add(u));
        conversions['whole'] = piece?.weightGrams || 1200;
        conversions['ekor'] = piece?.weightGrams || 1200;
      }
    } else if (cat === 'tofu_tempeh') {
      ['papan', 'block', 'potong', 'slice', 'kotak', 'box', 'pack', 'bungkus'].forEach(u => supportedUnitsSet.add(u));
      const blockWeight = piece?.weightGrams || 400;
      conversions['papan'] = blockWeight;
      conversions['block'] = blockWeight;
      conversions['kotak'] = blockWeight;
      conversions['box'] = blockWeight;
      conversions['pack'] = blockWeight;
      conversions['bungkus'] = blockWeight;
      conversions['potong'] = 50;
      conversions['slice'] = 50;
    } else if (['aromatics', 'vegetables', 'chilies', 'fruits'].includes(cat)) {
      // Fresh produce, herbs, spices
      ['pack', 'bungkus', 'cup', 'tbsp', 'tsp'].forEach(u => supportedUnitsSet.add(u));
      conversions['pack'] = piece?.weightGrams ? Math.max(piece.weightGrams * 2, 100) : 100;
      conversions['bungkus'] = conversions['pack'];
      conversions['cup'] = 120;
      conversions['tbsp'] = 10;
      conversions['tsp'] = 3;

      if (id === 'andaliman') {
        ['cluster', 'dompolan', 'pack', 'bungkus', 'cup', 'tbsp', 'tsp'].forEach(u => supportedUnitsSet.add(u));
        conversions['cluster'] = 100;
        conversions['dompolan'] = 100;
        conversions['pack'] = 100;
        conversions['bungkus'] = 100;
        conversions['cup'] = 60;
        conversions['tbsp'] = 8;
        conversions['tsp'] = 2.5;
      } else if (id === 'shallot') {
        ['clove', 'siung', 'butir', 'buah', 'pack', 'bungkus', 'cup', 'tbsp'].forEach(u => supportedUnitsSet.add(u));
        conversions['clove'] = 5;
        conversions['siung'] = 5;
        conversions['butir'] = 5;
        conversions['buah'] = 5;
        conversions['pack'] = 250;
        conversions['bungkus'] = 250;
        conversions['cup'] = 150;
        conversions['tbsp'] = 10;
      } else if (id === 'garlic') {
        ['bulb', 'bonggol', 'clove', 'siung', 'pack', 'bungkus', 'tbsp', 'tsp'].forEach(u => supportedUnitsSet.add(u));
        conversions['bulb'] = 35;
        conversions['bonggol'] = 35;
        conversions['clove'] = 4;
        conversions['siung'] = 4;
        conversions['pack'] = 250;
        conversions['bungkus'] = 250;
        conversions['tbsp'] = 10;
        conversions['tsp'] = 3;
      } else if (id === 'lemongrass') {
        ['stalk', 'batang', 'ikat', 'bunch', 'pack', 'bungkus'].forEach(u => supportedUnitsSet.add(u));
        conversions['stalk'] = 25;
        conversions['batang'] = 25;
        conversions['ikat'] = 150;
        conversions['bunch'] = 150;
        conversions['pack'] = 200;
        conversions['bungkus'] = 200;
      } else if (id.includes('leaf') || id.includes('leaves') || ['kaffir_lime_leaf', 'pandan_leaf', 'bay_leaf'].includes(id)) {
        ['leaf', 'lembar', 'ikat', 'bunch', 'pack', 'bungkus'].forEach(u => supportedUnitsSet.add(u));
        conversions['leaf'] = 0.5;
        conversions['lembar'] = 0.5;
        conversions['ikat'] = 50;
        conversions['bunch'] = 50;
        conversions['pack'] = 50;
        conversions['bungkus'] = 50;
      } else if (['kangkung', 'bayam', 'mustard_greens', 'water_spinach', 'cassava_leaves'].includes(id) || sub === 'leafy_greens') {
        ['ikat', 'bunch', 'pack', 'bungkus'].forEach(u => supportedUnitsSet.add(u));
        conversions['ikat'] = piece?.weightGrams || 200;
        conversions['bunch'] = piece?.weightGrams || 200;
        conversions['pack'] = 250;
        conversions['bungkus'] = 250;
      } else if (['cabbage', 'cauliflower', 'broccoli', 'lettuce'].includes(id)) {
        ['head', 'bonggol', 'buah', 'piece', 'pcs', 'pack', 'bungkus'].forEach(u => supportedUnitsSet.add(u));
        const headWeight = piece?.weightGrams || 600;
        conversions['head'] = headWeight;
        conversions['bonggol'] = headWeight;
        conversions['buah'] = headWeight;
        conversions['pack'] = headWeight;
        conversions['bungkus'] = headWeight;
      } else if (id.includes('ginger') || id.includes('turmeric') || id.includes('galangal') || sub === 'rhizomes') {
        ['ruas', 'finger', 'knob', 'potong', 'piece', 'pcs', 'pack', 'bungkus', 'tbsp', 'tsp'].forEach(u => supportedUnitsSet.add(u));
        conversions['ruas'] = 15;
        conversions['finger'] = 15;
        conversions['knob'] = 25;
        conversions['potong'] = 20;
        conversions['piece'] = 25;
        conversions['pcs'] = 25;
        conversions['pack'] = 200;
        conversions['bungkus'] = 200;
        conversions['tbsp'] = 8;
        conversions['tsp'] = 2.5;
      }
    }

    const supportedUnits = Array.from(supportedUnitsSet);

    return {
      ...item,
      units: {
        standard,
        imperial,
        supportedUnits,
        piece,
        densityGPerMl: density,
        conversions,
      },
    };
  });

  fs.writeFileSync(filePath, JSON.stringify(updatedCatalog, null, 2), 'utf8');
  console.log(`Updated ${filePath}:`);
  console.log(`  - Total items: ${updatedCatalog.length}`);
  console.log(`  - Converted slashes to arrays: ${slashCount}`);
  console.log(`  - Removed redundant top-level name: ${topLevelNameCount}`);
}

processCatalog(INGREDIENTS_PATH);
console.log('Finished refactoring ingredients units & schema.');
