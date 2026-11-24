# Firestore Security Rules Test Matrix

> **Security Verification & Firebase Emulator Test Cases**  
> *Allow/deny test cases, security attack regression tests, and emulator verification results for Cloud Firestore security rules.*

---
**[ 📚 Docs Portal ](./README.md)** | **[ 🔒 Security Rules ](./technical/TECH_SECURITY_RULES.md)** | **[ 🏗️ Tech Architecture ](./technical/TECH_ARCHITECTURE.md)**
---

## Identitiy Definitions

- Anonymous User
- Signed-in User A (Owner)
- Signed-in User B (Third Party)
- Household Member
- Chat Room Participant
- Admin Custom-Claim User

---

## Required Allow Cases

- User reads and updates their own `users/{uid}` (including user-mutable `allowChatFrom` restricted to `'anyone' | 'followed' | null`, without creating or mutating server-managed billing/subscription metadata) and `users_public/{uid}` documents with valid schema.
- Public profile reads `users_public/{uid}` without private user fields.
- Owner and household members read their own `ai_credit_accounts/{accountId}` documents (`periods`, `ledger`, `grants`).
- Signed-in user creates sanitized `parsed_cache/{sha256}` entries including optional multi-recipe `recipes` (<= 20 items), `canonicalUrl` (<= 1500 chars), and `cachedAt` timestamp.
- Signed-in user lists public recipes with `visibility == public`.
- Recipe author creates and updates a valid recipe without changing backend-owned aggregate fields.
- User creates/deletes their own recipe action docs: likes, saves, cooking plans.
- User reads and writes their own private adaptation/translation artifacts.
- Household member reads/writes valid pantry lines, pantry events, and shopping list parent documents.
- Chat participant reads room/messages and marks unread messages as read.
- Notification owner reads, marks read, and deletes their own notifications.
- Admin user calls admin-gated maintenance flows.

---

## Required Deny Cases

- Anonymous reads private app data or writes any user-owned data.
- User B reads User A private `users/{uid}` data.
- User B writes User A private recipe adaptations, translations, saved recipes, cooking plans, active sessions, notifications, or import jobs.
- Non-household member reads/writes household pantry or shopping documents.
- Non-chat participant reads/writes room messages.
- Client changes recipe social aggregate fields (`likesCount`, `ratingAverage`, `ratingCount`).
- Client injects legacy inline per-user social maps into recipe documents.
- Client creates oversized strings, negative counts/prices, or unsupported enum values.
- Client updates ownership fields (`userId`, `authorId`, `householdId`, participant ids) to hijack access.
- Client writes canonical food graph updates/deletes directly.
- Client reads or writes `billing_events/{eventId}`.
- Client reads or writes `ad_reward_events/{transactionId}` (AdMob SSV server-only replay log).
- Client creates or mutates server-owned subscription/billing metadata (`subscriptionTier`, `subscriptionStatus`, `subscriptionExpiresAtMillis`, `subscriptionProductId`, `subscriptionPlatform`, `subscriptionProvider`, `subscriptionOrderId`, `subscriptionVerifiedAt`, `revenueCatAppUserId`) on `users/{uid}`.
- Client writes `ai_credit_accounts/{accountId}` (`bonusCredits`, `periods`, `ledger`, `grants`).
- Expired paid owner bypasses free-tier household member limits (`maxAccounts == 1`).
- Client updates/deletes `parsed_cache/{hash}` entries or creates `parsed_cache` payloads with > 20 `recipes`, invalid `canonicalUrl` / `cachedAt`, or disallowed relationship keys.

---

## Attack Regression Set

- Create valid document, then update it with invalid schema.
- Add arbitrary `extraData` payload to writeable collections.
- Attempt `createdAt` and ownership mutation on update.
- Attempt 1MB string/list resource exhaustion payloads.
- Counter/action replay: attempt to increment aggregate fields without corresponding action docs.

---

## Emulator Test Coverage

- **H2 Harness** (`test/firestore_rules/h2_price_rules.test.cjs`): Price estimates & recipe cost sidecars (Passed on 2026-06-03).
- **H4 Harness** (`test/firestore_rules/h4_variation_rules.test.cjs`): Public variation & inspired recipe rules (Passed on 2026-06-03).
- **H5 Harness** (`test/firestore_rules/h5_data_mismatch_rules.test.cjs`): Atomic chat replies, imported recipe rules, and multi-recipe `parsed_cache` validation (`recipes`, `canonicalUrl`, `cachedAt`).
- **Security Audit Hardening** (`test/firestore_rules/security_audit_hardening.test.cjs`): Household squatting, chat/message hardening, RevenueCat billing field isolation, `billing_events` / `ad_reward_events` / `ai_credit_accounts` grants protection, server-side subscription expiration enforcement, and `allowChatFrom` enum/ownership validation.

---
**[ ⬆ Back to top ](#firestore-security-rules-test-matrix)**
