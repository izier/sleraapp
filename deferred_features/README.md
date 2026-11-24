# Deferred Features (Parked Outside Active Build)

`[Status: Parked Pre-Release — Excluded from Active Flutter Build & Functions Deploy]`

These modules are complete prototypes that are currently disabled pre-release via `FeatureFlags` or `remote_config.json`. To keep the pre-release B2C binary lean, avoid unused native SDKs (such as WebRTC), and eliminate dormant UI/code surface while retaining our prior engineering work for later phases, they are parked here under `deferred_features/` (excluded from Dart analysis via [`analysis_options.yaml`](../analysis_options.yaml)).

> **Note:** Duplicated code (such as redundant client-side HTML/API social scraping inside `web_recipe_extractor.dart` and unused `freezed`/`json_serializable` codegen deps) was **deleted permanently** rather than parked here.

---

## Parked Modules & Re-Integration Guide

### 1. `chat_calls/` — WebRTC 1:1 & Group Audio/Video Calls
- **Original locations:**
  - `lib/features/chat/domain/services/call_webrtc_service.dart`
  - `lib/features/chat/presentation/pages/call_screen_page.dart`
  - `lib/features/chat/presentation/providers/call_overlay_provider.dart`
  - `lib/features/chat/presentation/utils/call_permission_helper.dart`
  - `lib/features/chat/presentation/widgets/call_bubble.dart`
  - `lib/features/chat/presentation/widgets/call_pip_overlay.dart`
  - `test/features/chat/chat_call_and_group_session_test.dart` (snapshot before split)
- **Why parked:** Household Chat in pre-release is a lightweight utility for sharing recipes & grocery lists; `flutter_webrtc` bloats native Android/iOS binaries, and the root `incomingCallStreamProvider` added an active Firestore listener on every shell mount.
- **To restore:** Re-add `flutter_webrtc` to `pubspec.yaml`, move the Dart files back into `lib/features/chat/...`, restore `RouteNames.callScreen` in `app_router.dart`, restore `CallPipOverlay` in `app.dart`, restore `incomingCallStreamProvider` listener in `app_shell.dart`, and wire call buttons in `chat_detail_page.dart`, `chat_room_page.dart`, and `group_info_page.dart`.

### 2. `chat_ephemeral/` — View-Once & Timed Ephemeral Chat Media
- **Original locations:**
  - `lib/features/chat/presentation/pages/ephemeral_media_viewer_page.dart`
  - `lib/features/chat/presentation/widgets/ephemeral_media_picker_sheet.dart`
- **Why parked:** Ephemeral snap-style media was gated off behind `FeatureFlags.enableEphemeralMedia = false`.
- **To restore:** Move the viewer & picker back to `lib/features/chat/...` and wire them into `chat_room_page.dart`, `chat_image_editor_page.dart`, `chat_video_editor_page.dart`, and `voice_note_recorder_widget.dart`.

### 3. `bites_video_feed/` — Slera Bites Full-Screen Vertical Video Feed
- **Original locations:**
  - `lib/features/social/presentation/pages/video_feed_page.dart`
  - `lib/features/social/presentation/pages/bites_upload_page.dart`
  - `lib/features/social/presentation/widgets/bite_card.dart`
  - `lib/features/social/domain/services/video_preload_manager.dart`
  - `lib/features/social/presentation/providers/video_post_provider.dart`
  - `lib/features/profile/presentation/widgets/profile_user_bites_tab.dart`
  - `lib/features/chat/presentation/widgets/bite_bubble.dart`
  - Tests in `deferred_features/bites_video_feed/tests/`
- **Why parked:** Slera's pre-release social experience focuses on lightweight **Plates** (`Sajian` — photo + star rating + tweak note) instead of competing head-on with TikTok/Reels bandwidth and moderation cost.
- **To restore:** Move files back into `lib/features/...`, restore `RouteNames.videoFeed` & `RouteNames.bitesUpload` in `app_router.dart`, restore `FoodReelsCarouselWidget` in `home_page.dart` / `home_dashboard_widgets.dart`, and restore Bites tabs in Profile/Search/Saved.

### 4. `b2b_catering/` — B2B Catering Margin & Quotation Simulator
- **Original locations:**
  - `lib/features/recipe/presentation/widgets/catering_quotation_sheet.dart`
  - `test/features/recipe/catering_quotation_test.dart`
  - `test/features/recipe/cogs_margin_simulator_test.dart`
- **Why parked:** Slera is pre-release B2C only; Commercial B2B catering belongs to a later Horizon phase.
- **To restore:** Move back into `lib/features/recipe/presentation/widgets/` and wire `CateringQuotationSheet.show` inside `recipe_cost_tier_breakdown_sheet.dart`.

### 5. `market_radar/` — Hyperlocal Market Basket Trends & BigQuery Export
- **Original locations:**
  - `lib/features/shopping/presentation/widgets/subwidgets/slera_market_radar_sheet.dart`
  - `test/features/shopping/presentation/widgets/market_radar_sheet_test.dart`
  - `functions/src/market_trends.js` & `functions/test/market_trends.test.js`
  - `scripts/export_market_basket_bigquery.js`
- **Why parked:** Requires live k-anonymous crowd-contributed price telemetry (`>= MIN_K_ANONYMITY`) not available pre-launch.
- **To restore:** Move client sheet, backend function, and BigQuery exporter back; re-export `getregionalmarketbasket` in `functions/index.js`; and restore triggers in `home_quick_action_bar.dart`, `kitchen_tools_sheet.dart`, `shopping_page.dart`, and `shopping_summary_card.dart`.

### 6. `messaging_receipt_bot/` — WhatsApp / Telegram Receipt Forwarding Webhook
- **Original locations:**
  - `lib/features/pantry/presentation/providers/receipt_inbox_provider.dart`
  - `lib/features/pantry/presentation/widgets/subwidgets/receipt_inbox_banner.dart`
  - `lib/features/pantry/presentation/widgets/subwidgets/receipt_forwarder_pairing_sheet.dart`
  - `test/features/pantry/presentation/providers/receipt_inbox_provider_test.dart`
  - `test/features/pantry/presentation/widgets/receipt_inbox_banner_test.dart`
  - `functions/src/receipt_webhook.js` & `functions/test/receipt_webhook.test.js`
- **Why parked:** Automated WhatsApp/Telegram bot webhook ingestion awaits messaging provider verification and post-launch infra.
- **To restore:** Move client/function files back, re-export `receiptwebhook` in `functions/index.js`, and wire `ReceiptInboxBanner` / `ReceiptForwarderPairingSheet` in `pantry_list_content.dart` and `kitchen_tools_sheet.dart`.
