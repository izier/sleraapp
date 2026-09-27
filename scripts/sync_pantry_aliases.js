const fs = require('fs');
const path = require('path');

const catalog = JSON.parse(fs.readFileSync(path.join(__dirname, 'data', 'canonical_100_ingredients.json'), 'utf8'));
const pantryPath = path.join(__dirname, '..', 'lib', 'features', 'pantry', 'domain', 'services', 'pantry_ingredient.dart');
const content = fs.readFileSync(pantryPath, 'utf8');

const startMarker = '  static const Map<String, String> _aliases = {';
const startIdx = content.indexOf(startMarker);
const endIdx = content.lastIndexOf('  };');

if (startIdx === -1 || endIdx === -1) {
  console.error('Markers not found!');
  process.exit(1);
}

const before = content.substring(0, startIdx + startMarker.length);
const existingBlock = content.substring(startIdx + startMarker.length, endIdx);
const after = content.substring(endIdx);

// Extract existing keys
const regex = /'([^']+)':\s*'([^']+)'/g;
let match;
const existingKeys = new Set();
while ((match = regex.exec(existingBlock)) !== null) {
  existingKeys.add(match[1].toLowerCase().trim());
}

console.log('Existing alias keys:', existingKeys.size);

// Build new entries from catalog
const newEntries = [];
let newCount = 0;

for (const item of catalog) {
  const targetId = item.ingredientId;
  const syns = [
    ...(item.synonyms?.en || []),
    ...(item.synonyms?.id || [])
  ];
  for (const s of syns) {
    const clean = s.toLowerCase().trim();
    if (clean && !existingKeys.has(clean)) {
      existingKeys.add(clean);
      const escaped = clean.replace(/'/g, "\\'");
      newEntries.push("    '" + escaped + "': '" + targetId + "',");
      newCount++;
    }
  }
}

console.log('New entries to add:', newCount);

const newBlock = existingBlock.trimEnd() + '\n\n    // --- Catalog Multilingual & English Synonyms (Auto-Synchronized) ---\n' + newEntries.join('\n') + '\n';

const finalContent = before + newBlock + after;
fs.writeFileSync(pantryPath, finalContent, 'utf8');
console.log('Successfully updated pantry_ingredient.dart with total', existingKeys.size, 'aliases!');
