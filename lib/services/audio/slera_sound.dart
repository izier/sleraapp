/// Available sounds across Slera with their asset filenames.
enum SleraSound {
  // Inventory & Shopping (Category A)
  actionPop('sfx_action_pop.wav'),
  leftoverCleared('sfx_leftover_cleared.wav'),
  inventoryTransfer('sfx_inventory_transfer.wav'),

  // Cooking Mode & Alarms (Category B)
  timerAlarm('sfx_timer_alarm.wav', isLoopable: true),
  timerPreAlert('sfx_timer_pre_alert.wav'),
  cookingCompleted('sfx_cooking_completed.wav'),

  // AI & Intelligence (Category C)
  aiMagicRecipe('sfx_ai_magic_recipe.wav'),
  voiceMicStart('sfx_voice_mic_start.wav'),
  voiceMicStop('sfx_voice_mic_stop.wav'),
  marketRadarDeal('sfx_market_radar_deal.wav'),

  // Calling & Video (Category D)
  callIncoming('sfx_call_ringtone_incoming.wav', isLoopable: true),
  callOutgoing('sfx_call_ringback_outgoing.wav', isLoopable: true),
  callConnected('sfx_call_connected.wav'),
  callEnded('sfx_call_ended.wav'),

  // Chat & Social (Category E)
  messageSent('sfx_message_sent.wav'),
  messageReceived('sfx_message_received.wav'),
  socialLikeBookmark('sfx_social_like_bookmark.wav'),

  // Brand Sonic Identity (Category F)
  brandSonicLogo('sfx_brand_sonic_logo.wav');

  const SleraSound(this.fileName, {this.isLoopable = false});

  final String fileName;
  final bool isLoopable;

  String get assetPath => 'sounds/$fileName';
}

/// Types of haptic vibration paired with audio cues.
enum SleraHaptic { selection, light, medium, heavy, none }

