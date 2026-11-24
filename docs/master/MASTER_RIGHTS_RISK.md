# Slera Content Ingestion & Rights Risk Policy

> **Last verified against code: 2026-11-24**  
> **Target Audience: Product Manager, Legal, Operations, Engineering**

---

## 1. Core Content Ingestion Policy

[Status: Implemented — official embeds, ToS-safe metadata/user-provided fallback, and private-by-default imports]

Slera enables users to extract structured cooking data from shared web and social media links, keeping imported recipes `private` by default while displaying official platform embeds where supported.

> [!IMPORTANT]
> **Legal Baseline**: Content ingestion is subject to platform terms of service, applicable copyright law, and legal review. Slera does NOT claim ownership of external video content or recipe text.

---

## 2. Ingestion Principles & Storage Rules

[Status: Partially implemented — staffed DMCA channel still planned]

| Content Type | Handling & Storage Policy | Copyright & Attribution Rule | Status |
| --- | --- | --- | --- |
| **Recipe Ingredients & Steps** | Extracted via Gemini into structured JSON data stored `private` by default in the user's library. | Structured recipe facts (ingredients, measurements, instructions) are stored for personal kitchen execution. | `[Status: Implemented]` |
| **External Video Media** | Links to original `sourceUrl` and uses official step embeds (YouTube, TikTok `player/v1`, Instagram `/embed/captioned/`) without downloading or rehosting binaries; if a platform restricts metadata/embed access, guides the user to upload their own video/screenshots or paste captions. | Platform terms, copyright law, and source attribution govern every embed. | `[Status: Implemented]` |
| **Creator Attribution** | Preserves `canonicalUrl` as `sourceUrl` and `sourceAuthor` when provided by official oEmbed/Schema.org metadata. | Display a source link / "Watch on TikTok" / "Watch on Instagram" fallback action when present. | `[Status: Implemented]` |
| **Native Creator Bites** | Video binary uploaded directly by verified creators to `bites/$userId/$fileName` (`feature_bites_video_feed = false`). | Creator retains full ownership; grants Slera a non-exclusive license to display the video attached to structured recipes. | `[Status: Planned — Gated Off]` |

---

## 3. Ingestion Compliance & Official Embeds (Scraper-Free Pipeline)

`[Status: Implemented — Unofficial Scrapers Removed; Official Embeds & Guided Fallback Active]`

Unofficial third-party downloaders and HTML/proxy bypasses have been removed from `functions/src/video.js` and `lib/services/ai/web_recipe_extractor.dart`. Slera now operates strictly across three compliant ingestion tiers:

```
┌────────────────────────────────────────────────────────────────┐
│  TIER 1: OFFICIAL EMBEDS & OEMBED (ACTIVE)                     │ [Status: Implemented]
│  YouTube player/oEmbed, TikTok player/v1, IG /embed/captioned/ │
└───────────────────────────────▲────────────────────────────────┘
                                │
┌───────────────────────────────┴────────────────────────────────┐
│  TIER 2: PUBLIC SCHEMA.ORG & USER-PROVIDED FALLBACK (ACTIVE)   │ [Status: Implemented]
│  JSON-LD / OpenGraph blogs + user video / screenshot / caption │
└───────────────────────────────▲────────────────────────────────┘
                                │
┌───────────────────────────────┴────────────────────────────────┐
│  TIER 3: REMOVED — UNAUTHORIZED SCRAPING & PROXY DOWNLOADS     │ [Status: Removed]
│  Deleted from video.js & web_recipe_extractor.dart             │
└────────────────────────────────────────────────────────────────┘
```

1. **Tier 1 (Active — Official Embeds & Metadata)**: YouTube (`oEmbed`, captions, `fileUri`), official TikTok (`player/v1` step video embed & oEmbed), official Instagram (`/reel/{shortcode}/embed/captioned/` step embed & optional Meta oEmbed), and official X / Vimeo / Dailymotion / Streamable oEmbed APIs.
2. **Tier 2 (Active — User-Controlled Guided Fallback)**: Public Schema.org JSON-LD recipe blogs plus 1-tap user-provided video upload, screenshot OCR, or caption paste (`RecipeImportSheet`) when a social platform restricts automated metadata access. Imported recipes default to `private` visibility and retain `sourceUrl`.
3. **Future Goal (Gated Off in Phase 1)**: Native Creator Bites direct uploads (`feature_bites_video_feed = false`, `feature_bites_upload = false`) await staffed DMCA intake & formal legal review.

---

## 4. DMCA & Takedown Operations

[Status: Planned — automated `/video_reports` flag trigger (`> 3` flags) & `/audit_logs` exist in `functions/src/social_triggers.js`, but staffed DMCA intake & counter-notice workflows are not yet operational]

This is the target operational policy. It must not be presented as an active service commitment until reporting, moderation access, and audit logging are implemented and staffed.

### Takedown Workflow

```
┌────────────────────────────────────────────────────────┐
│ 1. NOTICE RECEIVED                                     │
│    Copyright holder submits report via app or email    │
└───────────────────────────┬────────────────────────────┘
                            │
                            ▼
┌────────────────────────────────────────────────────────┐
│ 2. IMMEDIATE HIDING                                    │
│    Target post status updated to "flagged_takedown"    │
└───────────────────────────┬────────────────────────────┘
                            │
                            ▼
┌────────────────────────────────────────────────────────┐
│ 3. AUDIT & CREATOR NOTIFICATION                        │
│    Notice logged in /video_reports; uploader notified │
└───────────────────────────┬────────────────────────────┘
                            │
                            ▼
┌────────────────────────────────────────────────────────┐
│ 4. RESOLUTION                                          │
│    Permanent deletion or counter-notice reinstatement  │
└────────────────────────────────────────────────────────┘
```

1. **Notice Submission**: Rights holders submit notices to `copyright@slera.app` or via in-app report triggers (`/video_reports`).
2. **Immediate Takedown**: Content flagged for copyright infringement is hidden from public feeds immediately (`status: "flagged_takedown"`).
3. **Audit Trail**: Every takedown action writes an immutable log entry in Cloud Firestore for legal compliance.

---

## 5. Document Navigation

- [Master Product Vision](./MASTER_PRODUCT.md)
- [Master Roadmap & P0 Safety Gate](./MASTER_ROADMAP.md)
- [Master README](../README.md)
- [Technical Architecture](../technical/TECH_ARCHITECTURE.md)
- [Technical Security Rules](../technical/TECH_SECURITY_RULES.md)
