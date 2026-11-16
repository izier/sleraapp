# Slera Content Ingestion & Rights Risk Policy

> **Last verified against code: 2026-08-06**  
> **Target Audience: Product Manager, Legal, Operations, Engineering**

---

## 1. Core Content Ingestion Policy

[Status: Planned — target policy; current code does not yet comply]

Slera enables users to extract structured cooking data from shared web and social media links. 

> [!IMPORTANT]
> **Legal Baseline**: Content ingestion is subject to platform terms of service, applicable copyright law, and legal review. Slera does NOT claim ownership of external video content or recipe text.

---

## 2. Ingestion Principles & Storage Rules

[Status: Planned — target policy; see current-code gap below]

| Content Type | Handling & Storage Policy | Copyright & Attribution Rule | Status |
| --- | --- | --- | --- |
| **Recipe Ingredients & Steps** | Extracted via Gemini 2.5 Flash as structured JSON data into user's private library. | Structured recipe facts (ingredients, measurements, instructions) are stored for personal kitchen execution. | `[Status: Implemented]` |
| **External Video Media** | **Target:** link to sources or use official embeds; do not download or rehost external video binaries without authorization. | Platform terms, copyright law, and legal review govern every source. | `[Status: Planned]` |
| **Creator Attribution** | Current recipes preserve `sourceUrl` and may preserve `sourceAuthor`; platform-specific handle and attribution completeness are not guaranteed. | Display a source link when present. | `[Status: Partially implemented]` |
| **Native Creator Bites** | Video binary uploaded directly by verified creators to `bites/$userId/$fileName`. | Creator retains full ownership; grants Slera a non-exclusive license to display the video attached to structured recipes. | `[Status: Planned]` |

---

## 3. Current-Code Gap and Migration Away from Fragile Direct Scraping

[Status: Planned]

The current backend pipeline relies on metadata extraction and HTML parsing (`video.js`) **and can download external video binaries or obtain them via a proxy for Gemini processing**. That behavior conflicts with the target policy and must be removed before the policy can be marked implemented. To maintain operational stability and respect platform terms, Slera is transitioning through three ingestion tiers:

```
┌────────────────────────────────────────────────────────┐
│  TIER 1: OFFICIAL CREATOR PUBLISHING & DIRECT OEMBED   │ [Status: Planned — Gated Off in Phase 1]
│  Native Creator Bites & official platform oEmbed APIs  │
└───────────────────────────▲────────────────────────────┘
                            │
┌────────────────────────────────────────────────────────┐
│  TIER 2: STRUCTURED METADATA & LINK INGESTION (CURRENT) │ [Status: Implemented]
│  OpenGraph, JSON-LD, YouTube Captions & Gemini Parsing │
└───────────────────────────▲────────────────────────────┘
                            │
┌────────────────────────────────────────────────────────┐
│  TIER 3: DEPRECATED SCRAPING & PROXY DOWNLOADS         │ [Status: Deprecated]
│  Direct video binary downloading & proxy bypasses      │
└────────────────────────────────────────────────────────┘
```

1. **Tier 1 (Future Goal — Gated Off in Phase 1)**: Direct creator publishing (`feature_bites_video_feed = false`, `feature_bites_upload = false`) and official platform oEmbed integration.
2. **Tier 2 (Current Baseline)**: Public metadata, OpenGraph tags, YouTube transcript APIs, and Gemini multi-modal text/image parsing.
3. **Tier 3 (Deprecated)**: Direct scraping, proxy bypasses, and unauthorized video downloading are strictly deprecated due to legal and operational fragility.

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
