# Slera Technical Feed Engine & Content Moderation

> **Last verified against code: 2026-08-06**  
> **Target Audience: Backend Engineers, Search/Feed Engineers, AI Agents**

---

## 1. Feed Engine Architecture & Ranking Algorithm

`[Status: Implemented]`

The legacy video feed queried unpaginated Firestore collections ordered purely by creation time (`video_post_provider.dart`). The target feed engine implements paginated, utility-indexed queries prioritizing pantry relevance and verified cooking outcomes.

```
┌────────────────────────────────────────────────────────┐
│               RAW CANDIDATE RETRIEVAL                  │
│ Query /video_posts where status == 'approved'          │
│ Limit: 20 items per page with cursor pagination        │
└───────────────────────────┬────────────────────────────┘
                                │
                                ▼
┌────────────────────────────────────────────────────────┐
│               PANTRY & UTILITY SCORING                 │
│  Score = (PantryMatch% * 0.40) + (CookedCount * 0.25)   │
│        + (SaveToCookRatio * 0.20) + (Recency * 0.15)    │
└───────────────────────────┬────────────────────────────┘
                                │
                                ▼
┌────────────────────────────────────────────────────────┐
│               RANKED CONSUMPTION FEED                  │
│ Cached in Riverpod State Notifier with preloading      │
└────────────────────────────────────────────────────────┘
```

### Ranking Formula

$$Score = (Match_{pantry} \times 0.40) + (Count_{cooked} \times 0.25) + (Ratio_{save\_to\_cook} \times 0.20) + (Recency_{decay} \times 0.15)$$

- **Pantry Match %**: Percentage of recipe ingredients currently present in user's active household pantry.
- **Cooked Count**: Total verified cooking completions logged by community users.
- **Save-to-Cook Ratio**: Ratio of users who saved the Bite and completed a cooking session.
- **Recency Decay**: Standard exponential decay based on post creation timestamp.

---

## 2. Video Upload Processing Pipeline & Review States

`[Status: Planned - P0 Requirement]`

Every video upload passes through an automated review pipeline before reaching public feeds.

```
┌───────────────────────────────┐
│ 1. UPLOAD TO STORAGE          │
│    File placed in storage:    │
│    bites/$userId/$fileName    │
└───────────────┬───────────────┘
                │
                ▼
┌───────────────────────────────┐
│ 2. FIRESTORE RECORD CREATED   │
│    Status: "pending_review"   │
└───────────────┬───────────────┘
                │
                ▼
┌───────────────────────────────┐
│ 3. AUTOMATED MODERATION CHECK │
│    Cloud Function inspects    │
│    text/images for safety     │
└───────┬───────────────┬───────┘
        │ PASS          │ FAIL
        ▼               ▼
┌───────────────┐ ┌───────────────┐
│ 4. APPROVED   │ │ 5. FLAGGED    │
│ Status:       │ │ Status:       │
│ "approved"    │ │ "flagged"     │
└───────────────┘ └───────────────┘
```

### Video Post Document Review States

| State | Visibility | Description | Status |
| --- | --- | --- | --- |
| `pending_review` | Creator Only | Initial state upon upload. Awaiting automated safety checks. | `[Status: Implemented]` |
| `approved` | Public Feed | Verified safe and attached to structured recipe. Eligible for feed ranking. | `[Status: Implemented]` |
| `flagged_moderation` | Hidden | Flagged by automated content checks for staff review. | `[Status: Implemented]` |
| `flagged_copyright` | Hidden | Subject to DMCA or copyright takedown notice (`MASTER_RIGHTS_RISK.md`). | `[Status: Implemented]` |

---

## 3. Abuse Reporting & Moderation Queue

`[Status: Implemented]`

### Firestore Schema: `/video_reports/{reportId}`

```json
{
  "reportId": "rep_987654321",
  "postId": "post_123456789",
  "reporterUserId": "user_abc123",
  "reason": "inappropriate_content",
  "details": "Description of issue",
  "status": "pending_staff_review",
  "createdAt": "2026-08-06T12:00:00Z"
}
```

### Automated Takedown Triggers (`functions/src/social_triggers.js`)

> **Phase 1 Rollout Note:** During Phase 1 Customer-First rollout, the Bites video reel feed (`feature_bites_video_feed`) and Bites creator uploads (`feature_bites_upload`) are disabled by default via Remote Config (`remote_config.json`) while core home discovery (`recipes` feed) and cook-mode retention are validated.

- When `/video_reports` count for a `postId` exceeds **3 unique reporter flags**, post status automatically transitions to `flagged_moderation` and is hidden from public feeds immediately.
- Writes an immutable audit entry into `/audit_logs/{logId}` for compliance review.

---

## 4. Document Navigation

- [Technical Architecture](./TECH_ARCHITECTURE.md)
- [Technical Security Rules](./TECH_SECURITY_RULES.md)
- [Technical Developer Rules & Gates](./TECH_DEV_RULES_GATES.md)
- [Master Roadmap & P0 Safety Gate](../master/MASTER_ROADMAP.md)
- [Master README](../README.md)
