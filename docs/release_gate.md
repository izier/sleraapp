# BUMBU Release Gate

Use this checklist before any public build, rules deploy, or production schema cutover.

## Required Commands

Run these from the repo root unless noted:

```powershell
flutter analyze lib test
flutter test
npm.cmd run lint --prefix functions
node -e "JSON.parse(require('fs').readFileSync('firestore.indexes.json','utf8')); console.log('firestore.indexes.json ok')"
npx.cmd -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes --project bumbu-351fc --dry-run
npm.cmd run test:rules:h2
npm.cmd run test:rules:h4
git diff --check
```

## Manual Smoke Checks

- Auth: sign up, sign in, verify email gate, reset password, logout.
- Recipe: create manual recipe, import text/link recipe, open detail, save, plan, like, rate.
- AI: spend and refund paths for recipe import, translation, adaptation, receipt OCR, and price estimate.
- Pantry/shopping: add pantry item, add shopping item, scan receipt, put away bought items, retry any failed pantry sync.
- Cooking: start cooking, adjust deduction review, finish cooking, undo pantry deduction.
- Social/chat: open feed/search, open profile, send chat text/photo/recipe, mark chat room read.
- Privacy: signed-out user cannot open app-only routes; non-owner cannot read private recipes or user-owned AI artifacts.
- Localization: repeat the main kitchen, recipe, auth, and notification paths in English and Indonesian.

## Deployment Notes

- Firestore is currently empty, so Workstream C backfills are deployed but not required for historical data.
- Do not broadly share the app until emulator rules tests cover the allow/deny matrix in `docs/firestore_rules_test_matrix.md`.
- `npm.cmd run test:rules:h2` is the first H2 subset, not the full matrix. It requires the Firestore emulator and may need npm/Firebase CLI network/cache access when `firebase-tools` is not already cached.
- `npm.cmd run test:rules:h4` covers the first public-variation and inspired-recipe relationship rules subset.
- If a command fails, fix the root cause and rerun the whole required command set before release.
