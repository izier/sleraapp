# SLERA Release Gate

Use this checklist before any public build, rules deploy, or production schema cutover.

## Codex / Windows Command Rule

Flutter commands can hang under the Windows sandbox. In Codex, run important Flutter/Dart commands with `sandbox_permissions: "require_escalated"`, a short justification, and a narrow prefix rule for the exact command, as documented in `AGENTS.md`.

Do not request broad shell access for validation. Escalate only the specific Flutter/Dart or Firebase gate command that needs it.

## Required Commands

Run these from the repo root unless noted:

```powershell
flutter analyze lib test
flutter test
npm.cmd run check:indexes
npm.cmd run check:functions
npm.cmd run check:rules
npx.cmd -y firebase-tools@latest deploy --only firestore:rules,firestore:indexes --project slera-351fc --dry-run
git diff --check
```

For non-Flutter checks only, use:

```powershell
npm.cmd run check:release:nonflutter
```

## Continuous Validation

GitHub Actions runs `.github/workflows/release-gate.yml` on pull requests and pushes to `main`.

- Flutter job: installs Flutter, runs `flutter analyze lib test`, `flutter test`, and checks whitespace in the submitted diff.
- Backend job: installs Node/Java dependencies and runs `npm.cmd run check:release:nonflutter`.

## Manual Smoke Checks

- Auth/profile: sign up, sign in, verify email gate, reset password, logout, edit display/profile fields, and confirm username constraints.
- Onboarding/preferences: complete the flow in English and Indonesian, then verify region, dietary, allergies, equipment, household, and quantity display state.
- Recipe: create manual recipe, import URL recipe, open detail, save, plan, like, comment/reply, rate, translate, adapt, and verify ingredient/media preservation.
- AI credits: confirm visible cost/denial/refund behavior for recipe import, translation, adaptation, receipt OCR, and generated price estimate paths.
- Pantry/shopping: add/edit/delete pantry item, add shopping item, add missing recipe ingredients, scan receipt, put away bought items, and retry failed pantry sync.
- Cooking: start cooking, use timers, review deductions, finish cooking, record leftovers, and undo pantry deduction where supported.
- Notifications/activity: receive/open pantry, cooking, social/system, and chat notifications; verify chat stays in chat surfaces and non-chat routes open the right context.
- Social/chat: search/open profile, follow/unfollow, report/block, send chat text/photo/recipe, reply to a message, mark room read, and test delete semantics.
- Privacy/security: signed-out users cannot open app-only routes; non-owners cannot read private recipes, households, user-owned AI artifacts, notifications, or chat rooms.
- Localization/accessibility: repeat core kitchen/recipe/auth/notification paths in English and Indonesian, and inspect long text on small screens.

## Deployment Notes

- Firestore is currently empty, so Workstream C backfills are deployed but not required for historical data.
- Do not broadly share the app until emulator rules tests cover the allow/deny matrix in `docs/firestore_rules_test_matrix.md`.
- `npm.cmd run check:rules` currently runs H2, H4, and H5 rules suites in one Firestore emulator session through `scripts/run_firestore_rules_gate.ps1`; it is not the full rules matrix.
- The Firestore emulator is pinned to `127.0.0.1:8085` in `firebase.json`. The wrapper cleans up only matching Firestore emulator Java processes for this project and refuses to stop unrelated processes on that port.
- Rules tests require the Firestore emulator and may need npm/Firebase CLI network/cache access when `firebase-tools` is not already cached. In Codex, run `npm.cmd run check:rules` or `npm.cmd run check:release:nonflutter` with narrow escalation when sandboxed npm/cache/network access fails.
- If a command fails, fix the root cause and rerun the whole required command set before release.
