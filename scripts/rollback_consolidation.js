/**
 * Slera Food Intelligence - Emergency Rollback Utility
 * 
 * Purpose:
 * Restores all food database seeders and data files from the pre-consolidation
 * snapshot (scripts/backups/pre_consolidation_20261018) in the event of an unexpected
 * failure or issue.
 * 
 * Usage:
 *   node scripts/rollback_consolidation.js
 */

const fs = require('fs');
const path = require('path');

const BACKUP_DIR = path.join(__dirname, 'backups', 'pre_consolidation_20261018');
const SCRIPTS_DIR = __dirname;

if (!fs.existsSync(BACKUP_DIR)) {
  console.error(`[ERROR] Backup snapshot directory not found at: ${BACKUP_DIR}`);
  process.exit(1);
}

function restoreRecursive(src, dest) {
  const stat = fs.statSync(src);
  if (stat.isDirectory()) {
    if (!fs.existsSync(dest)) fs.mkdirSync(dest, { recursive: true });
    for (const child of fs.readdirSync(src)) {
      restoreRecursive(path.join(src, child), path.join(dest, child));
    }
  } else {
    fs.copyFileSync(src, dest);
  }
}

console.log('====================================================================');
console.log('Slera Food Intelligence - Emergency Rollback Utility');
console.log('====================================================================');
console.log(`Restoring files from: ${BACKUP_DIR}`);
console.log(`Target destination   : ${SCRIPTS_DIR}`);

try {
  restoreRecursive(BACKUP_DIR, SCRIPTS_DIR);
  console.log('[SUCCESS] All files successfully restored from backup snapshot!');
} catch (err) {
  console.error('[FATAL ERROR] Failed to restore files:', err);
  process.exit(1);
}
