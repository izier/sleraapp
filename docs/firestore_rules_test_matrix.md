# Firestore Rules Test Matrix

This is the Workstream E emulator-test target. Rules are compiled by dry-run today; these cases should become automated Firebase Emulator assertions before a wider launch.

## Identities

- Anonymous user.
- Signed-in user A.
- Signed-in user B.
- Household member.
- Chat participant.
- Admin custom-claim user.

## Required Allow Cases

- User reads and updates their own `users/{uid}` and `users_public/{uid}` documents with valid schema.
- Public profile reads `users_public/{uid}` without private user fields.
- Signed-in user lists public recipes with `visibility == public`.
- Recipe author creates and updates a valid recipe without changing backend-owned aggregate fields.
- User creates/deletes their own recipe action docs: likes, saves, cooking plans.
- User reads and writes their own private adaptation/translation artifacts.
- Household member reads/writes valid pantry lines, pantry events, and shopping list parent documents.
- Chat participant reads room/messages and marks unread messages as read.
- Notification owner reads, marks read, and deletes their own notifications.
- Admin user calls admin-gated maintenance flows.

## Required Deny Cases

- Anonymous reads private app data or writes any user-owned data.
- User B reads User A private `users/{uid}` data.
- User B writes User A private recipe adaptations, translations, saved recipes, cooking plans, active sessions, notifications, or import jobs.
- Non-household member reads/writes household pantry or shopping documents.
- Non-chat participant reads/writes room messages.
- Client changes recipe social aggregate fields (`likesCount`, `ratingAverage`, `ratingCount`, etc.).
- Client injects legacy inline per-user social maps into recipe documents.
- Client creates oversized strings, oversized lists/maps, negative counts/prices, or unsupported enum values.
- Client updates ownership fields (`userId`, `authorId`, `householdId`, participant ids) to hijack access.
- Client writes canonical food graph updates/deletes directly.
- Client creates privileged/admin profile fields or custom claims through Firestore data.

## Attack Regression Set

- Create valid document, then update it with invalid schema.
- Add arbitrary `extraData` to every writeable collection.
- Attempt `createdAt` and ownership mutation on update.
- Attempt 1MB string/list/map resource exhaustion payloads.
- Query mismatch: run every app query against emulator with the expected authenticated identity.
- Counter/action replay: attempt to increment aggregate fields without corresponding action docs.

## Current Coverage

An H2-focused rules-unit harness now exists at `test/firestore_rules/h2_price_rules.test.cjs`, with the npm script `npm.cmd run test:rules:h2`.

Last H2 emulator run: passed on 2026-06-03.

Covered H2 cases:

- Generated national price estimates are user-owned, reject cross-user access, reject non-generated sources, reject invalid price bounds, and reject extra fields.
- Recipe cost sidecars are user-owned, reject cross-user access, require valid ingredient revisions and totals, and reject malformed payloads.
- Shopping history cost snapshots allow valid owner creates, allow household-member reads, reject unrelated/anonymous reads, reject invalid cost counts/totals, and remain create-only.
- Cooking history cost snapshots allow valid owner creates, allow household-member reads, reject unrelated reads, reject invalid cost payloads, reject direct cost mutation, and allow only the approved owner undo path.

An H4-focused rules-unit harness now exists at `test/firestore_rules/h4_variation_rules.test.cjs`, with the npm script `npm.cmd run test:rules:h4`.

Last H4 emulator run: passed on 2026-06-03.

Covered H4 cases:

- Backend-created public variation recipe documents are readable anonymously.
- Backend-created public inspired recipe documents are readable anonymously without appearing as `sourceType: variation`.
- Clients cannot directly create `sourceType: variation` recipe documents.
- Clients cannot write unsupported recipe relationship grades.
- Private `recipe_variation_audits` metadata is unreadable and unwritable from clients.

An H5-focused rules-unit harness now exists at `test/firestore_rules/h5_data_mismatch_rules.test.cjs`; it runs through `npm.cmd run check:rules`.

Last H5 emulator run: passed on 2026-06-04.

Covered H5 cases:

- Chat participants can create bounded reply payloads when `replyToId` points at an existing message in the same room.
- Message creation and room last-message/unread metadata can commit atomically in one batch.
- Chat replies to missing messages and oversized quoted text are rejected.
- Clients cannot create public imported recipe documents directly, but can create private imported recipe documents.
- Legacy `dailyAiUsage` and `lastQuotaReset` are read-only after user creation.
- Canonical food graph writes to `ingredients`, `ingredients_canonical`, and `products_canonical` are server-owned, while client contribution documents remain allowed.

## Remaining Gap

The wider release matrix above still needs automated emulator tests for broader profile bootstrap, pantry/shopping list membership, notifications, comments/ratings, reports, AI credit docs, public variation function idempotency, and admin-gated maintenance flows before public release.
