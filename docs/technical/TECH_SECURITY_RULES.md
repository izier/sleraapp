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

Before deployment, implement this as one migration: update the Flutter writer,
backfill existing documents or retain `creatorId` consistently, add the complete
field allowlist and server-owned counters, then add emulator tests.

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
