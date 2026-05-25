# Task Management

- [x] Fix Household Duplication and Account Deletion
	- [x] Update `AuthNotifier` with deterministic household IDs and `WriteBatch`
	- [x] Reorder deletion sequence in `deleteAccount` (sub-collections first)
	- [x] Strengthen `firestore.rules` with ID-pattern awareness
	- [x] Verify fix for multiple households (idempotency)
	- [x] Verify fix for `permission-denied` in deletion
- [x] Build BUMBU Intelligence Backbone & monetizable Knowledge Graph
	- [x] Update `recipe-parser.txt` with high-fidelity hero image and hardware extraction
	- [x] Update `Recipe` and `Ingredient` entities with canonical IDs and origin regions
	- [x] Implement Regional PPP cost intelligence logic
	- [x] Add Firestore rules for Intelligence Backbone (`ingredients_canonical`, etc.)
	- [x] Verify cross-feature integration
