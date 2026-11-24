# Slera Technical Security Rules & Auth Contracts

> **Last verified against code: 2026-08-06**  
> **Target Audience: Backend Engineers, Security Auditors, AI Agents**

---

## 1. Cloud Functions Server-Side Auth & App Check Contract

`[Status: Implemented]`

To protect expensive Gemini AI extraction and video reprocessing workloads from unauthorized abuse and cost exposure, all HTTP-triggered Cloud Functions MUST enforce server-side authentication.

```
┌────────────────────────────────────────┐
│ CLIENT (recipe_import_service.dart)    │ [Status: Implemented]
│ 1. Get Auth ID Token: auth.getIdToken()│
│ 2. Get App Check: appCheck.getToken()  │
│ 3. Send HTTP Headers                   │
└───────────────────┬────────────────────┘
                    │
                    ▼  HTTPS Request with Authorization & X-Firebase-AppCheck
                    │
┌───────────────────┴────────────────────┐
│ SERVER (functions/src/video.js)        │ [Status: Implemented]
│ 1. Verify App Check Header             │
│ 2. Verify Bearer ID Token              │
│ 3. Reject invalid (HTTP 401/403)       │
│ 4. Process Gemini AI Workload          │
└────────────────────────────────────────┘
```

### Client Responsibilities (`lib/features/recipe_parser/data/services/recipe_import_service.dart`)

- Client MUST fetch current Firebase Auth ID token and attach header: `Authorization: Bearer <idToken>`.
- Client MUST fetch Firebase App Check token and attach header: `X-Firebase-AppCheck: <appCheckToken>`.

### Server Verification Requirements (`functions/src/video.js`)

The implementation must verify both tokens with the Firebase Admin SDK. Checking
only that `X-Firebase-AppCheck` is present is not verification. Both checks must
complete before scraping, downloading, proxy calls, or Gemini invocation; then
apply per-user rate and cost limits.

---

## 2. Cloud Firestore Security Rules Specification

### Current State Vulnerability Notice

> [!CAUTION]
> **Audit Finding (`firestore.rules:2389`)**: The existing rule allows any signed-in user to create, alter, or delete ANY video post:
> ```firestore
> match /video_posts/{postId} {
>   allow read: if true;
>   allow create, update, delete: if signedIn(); // VULNERABLE
> }
> ```

### Target Hardened Firestore Rules (`firestore.rules`)

`[Status: Implemented]`

```firestore
match /video_posts/{postId} {
  // Target schema decision: rename current `creatorId` to `userId` everywhere
  // before deploying these rules, or consistently retain `creatorId` instead.
  // Public read access for published posts
  allow read: if resource.data.status == 'approved' 
              || (signedIn() && resource.data.userId == request.auth.uid);

  // Creation: Authenticated user creating post for themselves
  allow create: if signedIn()
                && request.resource.data.userId == request.auth.uid
                && request.resource.data.status == 'pending_review'
                && request.resource.data.viewsCount == 0
                && request.resource.data.likesCount == 0;

  // Update: Owner can edit metadata, but CANNOT tamper with status or counters
  allow update: if signedIn()
                && resource.data.userId == request.auth.uid
                && request.resource.data.userId == resource.data.userId
                && request.resource.data.viewsCount == resource.data.viewsCount
                && request.resource.data.likesCount == resource.data.likesCount
                && request.resource.data.status == resource.data.status;

  // Delete: owner. Admin access requires a separately defined and tested
  // custom-claim helper; do not reference an undefined `isAdmin()` function.
  allow delete: if signedIn() && (
    resource.data.userId == request.auth.uid
  );
}
```

### Security Audit Hardening Contract (2026-10-09)

`[Status: Implemented]`

A full static analysis and red-team penetration test review resolved the following access control vulnerabilities across Firestore:

1. **Household ID Squatting & Query Isolation**: `isHouseholdMember()` now enforces `!householdId.matches('^private_.*')` on regular document lookups, and `households/{householdId}` create requires `householdId == 'private_' + request.auth.uid && memberIds == [request.auth.uid]` if prefixed with `private_`. On `households/{householdId}`, `allow get` preserves the strict `private_*` anti-squatting guard while `allow list` allows statically provable membership queries (`signedIn() && request.auth.uid in resource.data.memberIds`).
2. **Chat Room & Message Protection**: Dropped `!exists(...)` read/participant loopholes and removed client self-add on room update. Added `validChatMessage()` requiring `replyToId` existence and string length limits. Restricted non-sender updates so text/type cannot be altered or impersonated.
3. **Messaging Pairing Codes**: `messaging_link_codes` reads are restricted to verified household members (`isHouseholdMember(resource.data.householdId)`). Client create enforces field whitelist and authenticates caller ownership.
4. **Block Removal Prevention**: Blocked users can no longer delete or read block records in `users/{userId}/blocked_users/{targetUserId}`. Restricted strictly to `isSelf(userId)`.
5. **Deletion Request Integrity**: `validDeletionRequest()` enforces that all provided identity fields (`userId` and `uid`) match `request.auth.uid`.
6. **Video Posts Moderation Enforcement**: `video_posts` create enforces status `'pending_review'`, initial 0 counters, and creator identity. Updates prohibit changing status, viewsCount, or likesCount client-side.
7. **Reviews & Collaborator Escalation**: `recipes/{id}/reviews` prevents updating `userId`. `lists/{id}` and `collections/{id}` restrict non-owner collaborators to content modifications without mutating `visibility`, `collaboratorIds`, or `householdId`.
8. **Call & Cooking Sessions**: Prevented callers from initiating calls to users who blocked them. Enforced immutability of `callerId` and `receiverId` on call updates, and added `call_sessions/{callId}/signals/{signalId}` rules (`validCallSignalDocument()`) restricting WebRTC SDP/ICE signaling reads and writes to the authenticated sender/target peers. Enforced household verification and `hostUserId` immutability on `group_cook_sessions`.
9. **Rule Hygiene**: Consolidated duplicate `notifications`, `ingredient_prices`, and `ingredient_price_index` match blocks. Removed unused helper functions. Safe custom claim access via `token.get('admin', false)` prevents runtime evaluation errors.
10. **Pre-Release Rules & Plates Hardening (`parsed_cache`, `households`, `plates`)**:
    - `parsed_cache/{urlHash}` locked down server-only (client reads/writes denied) to prevent arbitrary cross-user scrape enumeration.
    - Household `inviteCode` query/join rules enforced against unauthorized cross-household discovery/joins.
    - `plates/{plateId}` rules allow public reads (`allow read: if true`), require authenticated owner creation (`authorId == request.auth.uid`, valid `recipeId`, `notes` length cap), enforce `authorId` & `recipeId` immutability on update, and restrict deletes to the plate author.
    - Server-rendered share cards (`rendersharecard` in `functions/src/social.js`) support both `recipes` and `plates` with `escapeHtml` XSS escaping.

---

## 3. Firebase Storage Security Rules Specification

`[Status: Implemented]`

### Code-Grounded Storage Path

- Current client upload path: `bites/$userId/$fileName` (`lib/services/firebase/storage_service.dart:100`).

### Storage Security Rules (`storage.rules`)

```storage
rules_version = '2';
service firebase.storage {
  match /b/{bucket}/o {
    
    // User Bites Video Upload Path
    match /bites/{userId}/{fileName} {
      allow read: if true;
      allow create: if request.auth != null
                    && request.auth.uid == userId
                    && request.resource.size < 100 * 1024 * 1024 // 100MB Max
                    && request.resource.contentType.matches('video/.*');
      allow update, delete: if request.auth != null
                            && request.auth.uid == userId;
    }

    // User Profile & Recipe Image Assets
    match /users/{userId}/{allPaths=**} {
      allow read: if true;
      allow write: if request.auth != null && request.auth.uid == userId;
    }
  }
}
```

Add the `storage` entry to `firebase.json` and deploy/test these rules. MIME
metadata is only an initial client-side gate; server-side moderation must inspect
the uploaded content before publication.

---

## 4. Document Navigation

- [Technical Architecture](./TECH_ARCHITECTURE.md)
- [Technical Feed Engine & Moderation](./TECH_FEED_MODERATION.md)
- [Technical Developer Rules & Gates](./TECH_DEV_RULES_GATES.md)
- [Master Product Vision](../master/MASTER_PRODUCT.md)
- [Master README](../README.md)
