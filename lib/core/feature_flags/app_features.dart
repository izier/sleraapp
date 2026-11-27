/// Enum representing all toggleable application capabilities and modules in Slera.
/// Used for both infrastructure cost/budget kill-switches and subscription tier gating.
enum AppFeature {
  // --- AI & Intelligent Automation (Vertex AI / Gemini) ---
  /// Parsing recipe details from raw web URLs.
  aiRecipeParserWeb(
    remoteConfigKey: 'feature_ai_recipe_parser_web',
    displayName: 'AI Web Recipe Import',
    isBudgetCritical: true,
  ),

  /// Multimodal recipe extraction from video links (TikTok, Reels, Shorts).
  aiRecipeParserVideo(
    remoteConfigKey: 'feature_ai_recipe_parser_video',
    displayName: 'AI Video Recipe Import',
    isBudgetCritical: true,
  ),

  /// Camera/gallery receipt OCR scanner for instant grocery logging.
  aiReceiptOcr(
    remoteConfigKey: 'feature_ai_receipt_ocr',
    displayName: 'AI Receipt OCR Scanner',
    isBudgetCritical: true,
  ),

  /// AI-powered recipe adaptation for dietary and allergen substitutions.
  aiRecipeAdaptation(
    remoteConfigKey: 'feature_ai_recipe_adaptation',
    displayName: 'AI Dietary Recipe Adaptation',
    isBudgetCritical: true,
  ),

  /// Automated multi-language recipe translation.
  aiRecipeTranslation(
    remoteConfigKey: 'feature_ai_recipe_translation',
    displayName: 'AI Recipe Translation',
    isBudgetCritical: false,
  ),

  /// AI Pantry Chef meal recommendations based on on-hand ingredients.
  aiMealSuggestions(
    remoteConfigKey: 'feature_ai_meal_suggestions',
    displayName: 'AI Pantry Meal Suggestions',
    isBudgetCritical: true,
  ),

  // --- Live Communication & Media (Bandwidth & Signaling) ---
  /// Real-time WebRTC 1-on-1 and group video calling.
  liveVideoCalling(
    remoteConfigKey: 'feature_live_video_calling',
    displayName: 'Live Video Cooking Calls',
    isBudgetCritical: true,
  ),

  /// Real-time hands-free audio calling in kitchen chat.
  liveAudioCalling(
    remoteConfigKey: 'feature_live_audio_calling',
    displayName: 'Live Audio Calls',
    isBudgetCritical: true,
  ),

  /// Voice audio note recording and sharing in chat.
  voiceNotes(
    remoteConfigKey: 'feature_voice_notes',
    displayName: 'Voice Audio Notes',
    isBudgetCritical: false,
  ),

  /// Voice capture for batch grocery and pantry logging.
  voiceItemCapture(
    remoteConfigKey: 'feature_voice_item_capture',
    displayName: 'Voice Item Capture',
    isBudgetCritical: false,
  ),

  // --- Social & Media Streaming (Cloud Storage & Egress) ---
  /// Vertical TikTok-style short video feed ("Bites").
  bitesVideoFeed(
    remoteConfigKey: 'feature_bites_video_feed',
    displayName: 'Bites Video Reel Feed',
    isBudgetCritical: true,
  ),

  /// Video bite creator, in-app trimming, and uploading to Cloud Storage.
  bitesUpload(
    remoteConfigKey: 'feature_bites_upload',
    displayName: 'Bites Video Upload',
    isBudgetCritical: true,
  ),

  // --- Market Price Intelligence (Firestore Reads & Analytical Sync) ---
  /// 9 Bahan Pokok commodity radar, trend mover badges, and venue spreads.
  marketRadarTrends(
    remoteConfigKey: 'feature_market_radar_trends',
    displayName: 'Market Radar & Price Trends',
    isBudgetCritical: false,
  ),

  /// Multi-store route optimization and budget basket allocation.
  basketOptimization(
    remoteConfigKey: 'feature_basket_optimization',
    displayName: 'Basket Store Optimization',
    isBudgetCritical: false,
  ),

  /// Traditional market vs Supermarket vs Wholesale price spread comparison.
  storePriceComparison(
    remoteConfigKey: 'feature_store_price_comparison',
    displayName: 'Store Price Spread Comparison',
    isBudgetCritical: false,
  ),

  // --- Household, Kitchen & Offline Storage ---
  /// Multi-user kitchen sync across household members (invite codes & sync).
  multiKitchenHousehold(
    remoteConfigKey: 'feature_multi_kitchen_household',
    displayName: 'Household Kitchen Sharing',
    isBudgetCritical: false,
  ),

  /// Unlimited Hive-based offline recipe caching for cooking without internet.
  offlineRecipeCache(
    remoteConfigKey: 'feature_offline_recipe_cache',
    displayName: 'Offline Recipe Caching',
    isBudgetCritical: false,
  ),

  /// Barcode scanning linked to Open Food Facts product database.
  barcodeScanner(
    remoteConfigKey: 'feature_barcode_scanner',
    displayName: 'Barcode Scanner',
    isBudgetCritical: false,
  ),

  /// Automated staple restock calculation and prediction evaluator.
  autoReplenish(
    remoteConfigKey: 'feature_auto_replenish',
    displayName: 'Auto-Replenish Evaluator',
    isBudgetCritical: false,
  ),

  // --- Monetization & Advertising ---
  /// AdMob native feed ads and opt-in rewarded AI credits for free users.
  ads(
    remoteConfigKey: 'feature_ads_enabled',
    displayName: 'In-App Advertisements',
    isBudgetCritical: false,
  ),

  // --- Commerce Integrations ---
  /// Multi-item Instacart IDP Recipe Page link export (US/CA).
  instacartIdp(
    remoteConfigKey: 'feature_instacart_idp_enabled',
    displayName: 'Instacart Multi-Item Cart',
    isBudgetCritical: false,
  );

  const AppFeature({
    required this.remoteConfigKey,
    required this.displayName,
    required this.isBudgetCritical,
  });

  /// Key identifier configured in Firebase Remote Config.
  final String remoteConfigKey;

  /// User-friendly label for display in paywalls, settings, or debugging sheets.
  final String displayName;

  /// Whether this feature has a direct high-cost impact on cloud infrastructure
  /// bills (Vertex AI, Cloud Storage egress, or video/audio servers).
  final bool isBudgetCritical;
}
