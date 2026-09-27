# Slera Master Roadmap & Defensible Metrics

> **Last verified against code: 2026-08-06**  
> **Target Audience: Product Manager, Team Leads**

---

## 1. Phase 0 (P0 Gate) - Platform Safety & Integrity

`[Status: Implemented / Verified]`

> [!CAUTION]
> **P0 Prerequisite Gate**: Public user-generated video publishing ("Creator Bites") is BLOCKED until every item in the Phase 0 Safety Gate passes its concrete acceptance test.

### P0 Pass/Fail Acceptance Criteria Matrix

| Security & Safety Area | Target Component | Concrete Pass/Fail Acceptance Criteria | Status |
| --- | --- | --- | --- |
| **Server-Side Auth & App Check Verification** | `functions/src/video.js` | **PASS**: Requests missing a valid `Authorization: Bearer <idToken>` or `X-Firebase-AppCheck` header return HTTP 401/403 immediately without triggering Gemini processing. | `[Status: Implemented]` |
| **Firestore `video_posts` Hardening** | `firestore.rules` | **PASS**: Security rule tests confirm signed-in User A cannot mutate or delete User B's post, and cannot tamper with metrics (`viewsCount`, `likesCount`). | `[Status: Implemented]` |
| **Storage Upload Security** | `storage.rules` | **PASS**: Storage upload to `bites/$userId/$fileName` fails if unauthenticated, if `contentType` is non-video, or if file size exceeds 100MB cap. | `[Status: Implemented]` |
| **Moderation & Review Queue** | Firestore & Functions | **PASS**: Uploaded video post defaults to `status: "pending_review"` and is hidden from public feeds until status becomes `approved`. | `[Status: Implemented]` |
| **Controller Ownership & Lifecycle Fix** | `video_feed_page.dart` & `video_preload_manager.dart` | **PASS**: Video feed page navigation throws zero `late final` reassignment exceptions and performs zero double-disposals of `VideoPlayerController`. | `[Status: Implemented]` |
| **Reporting & Audit Operations** | `functions/src/social_triggers.js` | **PASS**: Submitting a video report creates a `/video_reports/{id}` document, logs audit trail, and auto-flags posts exceeding report threshold. | `[Status: Implemented]` |

---

## 2. Product Development Roadmap

### Phase 1: Kitchen Execution Utility

`[Status: Implemented / Polishing]`

- [x] AI Recipe Import from URLs (`recipe_import_service.dart`). `[Status: Implemented]`
- [x] Multi-source recipe parsing (HTML, YouTube captions, Gemini 2.5 Flash). `[Status: Implemented]`
- [x] Pantry matching engine & ingredient gap detection (`recipe_pantry_matcher.dart`). `[Status: Implemented]`
- [x] Step-by-step cooking mode with interactive timers & checklists. `[Status: Implemented]`
- [x] Cooking session state persistence & recovery (`cooking_provider.dart`). `[Status: Implemented]`

### Phase 2: Household Collaboration & Regional Grocery

`[Status: Implemented]`

- [x] Multi-account household sync (`household.js`, Firestore rules). `[Status: Implemented]`
- [x] Automated shopping gap consolidation & duplicate item merging. `[Status: Implemented]`
- [x] Regional grocery price estimation (Indonesia regional datasets). `[Status: Implemented]`
- [x] Receipt scanning OCR & put-away automation. `[Status: Implemented]`
- [x] AI Credit daily guardrails & tier management (`ai_credit_policy.dart`). `[Status: Implemented]`

### Phase 3: Creator-Led Cookable Bites

`[Status: Implemented]`

- [x] P0 Platform Safety Gate execution & verification. `[Status: Implemented]`
- [x] Creator publishing requirement: every Bite must link to a verified structured recipe. `[Status: Implemented]`
- [x] Outcome metrics tracking (Cooked count, Pantry match %, Save-to-cook conversion). `[Status: Implemented]`
- [x] Paginated, pantry-aware feed algorithm replacing global newest-first query. `[Status: Implemented]`
- [ ] Verified Creator Profiles & attribution badges. `[Status: Planned]`

### Phase 4: Indirect Growth & Grocery Handoff

`[Status: Planned]`

- [x] Affiliate grocery checkout handoff (direct cart insertion & text payload). `[Status: Implemented]`
- [ ] Platform oEmbed & official creator integration partnerships. `[Status: Planned]`
- [ ] Shared household meal prep scheduling & calendar sync. `[Status: Planned]`
- [ ] Creator monetization & tips distribution based on cook completions. `[Status: Planned]`

### Phase 5: Food Intelligence & Multi-Scale Analytics

`[Status: Implemented / Expanding]`

- [x] On-device edge OCR pre-filtering (`google_mlkit_text_recognition`) & deterministic retail regex (`OnDeviceOcrService`). `[Status: Implemented]`
- [x] Zero-friction messaging receipt ingestion (WhatsApp & Telegram webhooks + FCM alerts). `[Status: Implemented]`
- [x] Commercial kitchen costing & catering quotation suite (`CateringQuotationSheet`). `[Status: Implemented]`
- [x] Google BigQuery lakehouse Change Data Capture (CDC) streaming triggers with K-anonymity ($k \ge 50$) and Uber H3 spatial indexing (`bigquery_export.js`). `[Status: Implemented]`
- [ ] Self-serve B2B restaurant subscription tier & supplier benchmarking. `[Status: Planned]`
- [ ] Monthly public Volatile Food CPI bulletin export. `[Status: Planned]`

---

## 3. Defensible Execution Metrics

Slera measures success through kitchen execution and user retention outcomes, NOT passive video scroll time:

```
┌───────────────────────────────┐      ┌───────────────────────────────┐
│     IMPORT COMPLETION RATE    │      │  RECIPE-TO-SHOPPING CONV. %   │
│  % of shared links turned into│ ────►│ % of saved recipes turned into│
│      structured recipes       │      │     active shopping lists     │
└───────────────────────────────┘      └───────────────┬───────────────┘
                                                       │
                                                       ▼
┌───────────────────────────────┐      ┌───────────────────────────────┐
│  CREATOR SAVE-TO-COOK RATE %  │      │  SHOPPING-TO-COOKED CONV. %   │
│   % of saved Creator Bites    │◄─────│ % of shopping list items that │
│      actually cooked          │      │     result in cooked meals    │
└───────────────────────────────┘      └───────────────────────────────┘
```

| Metric | Business Focus | Target Benchmark | Status |
| --- | --- | --- | --- |
| **Import-to-Recipe Completion %** | Import reliability & parser quality | > 85% successful imports | `[Status: Implemented]` |
| **Recipe-to-Shopping Conversion %** | Intent activation | > 40% recipes added to shopping | `[Status: Implemented]` |
| **Shopping-to-Cooked Conversion %** | Execution completion | > 60% list items cooked | `[Status: Implemented]` |
| **Weekly Meals Completed** | Core user retention & habit loop | > 3.5 meals / household / week | `[Status: Implemented]` |
| **Pantry-Match Accuracy %** | Inventory trust & confidence | > 90% accurate pantry matches | `[Status: Implemented]` |
| **Creator Bite Save-to-Cook Rate** | Creator content utility | > 25% saves converted to cooks | `[Status: Planned]` |

---

## 4. Document Navigation

- [Master Product Vision](./MASTER_PRODUCT.md)
- [Master Rights & Legal Policy](./MASTER_RIGHTS_RISK.md)
- [Master README](../README.md)
- [Technical Architecture](../technical/TECH_ARCHITECTURE.md)
- [Technical Security Rules](../technical/TECH_SECURITY_RULES.md)
