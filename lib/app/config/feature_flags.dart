class FeatureFlags {
  const FeatureFlags({
    required this.enableAIParsing,
    required this.enableSocialFeed,
    required this.enablePantry,
    required this.enableShopping,
    required this.enableCookingMode,
    required this.enablePersonalization,
  });

  factory FeatureFlags.defaultFlags() {
    return const FeatureFlags(
      enableAIParsing: true,
      enableSocialFeed: true,
      enablePantry: true,
      enableShopping: true,
      enableCookingMode: true,
      enablePersonalization: true,
    );
  }
  /// Hides WhatsApp/Telegram receipt forwarder pairing entry points until
  /// bot handles and webhook OCR media processing are live.
  static const bool enableMessagingReceiptForwarder = false;

  /// Hides experimental WebRTC audio/video call triggers in chat rooms until
  /// Horizon-2 TURN/signaling reliability is prioritized.
  static const bool enableChatCalls = false;

  /// Hides B2B catering quotation export triggers until Horizon-2+ catering
  /// tier launch.
  static const bool enableB2BCatering = false;

  /// Hides ephemeral/view-once media toggles in chat editors and voice
  /// recorders until Horizon-2+ chat feature prioritization.
  static const bool enableEphemeralChatMedia = false;

  final bool enableAIParsing;
  final bool enableSocialFeed;
  final bool enablePantry;
  final bool enableShopping;
  final bool enableCookingMode;
  final bool enablePersonalization;
}
