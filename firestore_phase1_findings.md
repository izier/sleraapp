# Firestore Phase 1 Findings

Target project: `bumbu-351fc`

Database:

* Name: `projects/bumbu-351fc/databases/(default)`
* Edition: `STANDARD`
* Type: `FIRESTORE_NATIVE`

Key app access patterns reviewed:

* `users_public` is publicly queried for profiles, username checks, household member lookup, followers, and following lists.
* Email/password login currently resolves usernames by reading `email` from `users_public`.
* Client code writes cross-user notification documents for follow and chat events, while rules deny notification creates.
* Chat receivers update `chat_rooms/{roomId}/messages/{messageId}.isRead`, while current rules only allow sender updates.
* Product mapping and regional price aggregation use client merge/increment writes against public collections.

Phase 1 decisions:

* Keep `users_public` readable, but remove `email` from its allowed schema and client sync payloads.
* Add an App Check protected HTTPS function for username-to-email resolution.
* Keep notifications as backend-created for cross-user events, with client updates limited to marking/deleting the current user's own notifications.
* Allow chat receivers to update only `isRead`, leaving all message content and ownership fields immutable.
* Add append-only contribution collections for product mappings and ingredient prices; aggregate public `products` and `ingredient_prices` with Admin SDK triggers.

Remaining assumptions:

* The username lookup endpoint still returns an email to the app so Firebase Auth email/password login can continue; App Check reduces abuse, but stronger long-term protection would require a different auth alias architecture.
* Public recipes and public profiles remain unauthenticated-readable by product design.
* Full schema validation for every recipe/media/user/private subcollection remains a later hardening pass because the current app writes wide, evolving documents.
