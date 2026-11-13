import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/security/screen_security_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/chat_message.dart';
import '../providers/chat_provider.dart';

class EphemeralMediaViewerPage extends ConsumerStatefulWidget {
  const EphemeralMediaViewerPage({
    super.key,
    required this.roomId,
    required this.message,
    this.localFilePath,
  });

  final String roomId;
  final ChatMessage message;
  final String? localFilePath;

  @override
  ConsumerState<EphemeralMediaViewerPage> createState() =>
      _EphemeralMediaViewerPageState();
}

class _EphemeralMediaViewerPageState
    extends ConsumerState<EphemeralMediaViewerPage> {
  Timer? _countdownTimer;
  int _remainingMs = 0;
  int _totalMs = 0;
  bool _isSender = false;

  @override
  void initState() {
    super.initState();
    // Enable native screenshot and screen recording protection
    ScreenSecurityService.enableSecureScreen();

    final currentUser = ref.read(authStateProvider).value;
    _isSender = currentUser != null && currentUser.id == widget.message.senderId;

    if (!_isSender) {
      // Mark as opened in Firestore only for receiver
      ref.read(chatControllerProvider).markMediaAsOpened(
        roomId: widget.roomId,
        messageId: widget.message.id,
      );

      if (widget.message.ephemeralSeconds != null &&
          widget.message.ephemeralSeconds! > 0) {
        _totalMs = widget.message.ephemeralSeconds! * 1000;
        _remainingMs = _totalMs;
        _startCountdown();
      }
    }
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted) return;
      setState(() {
        _remainingMs -= 50;
        if (_remainingMs <= 0) {
          _countdownTimer?.cancel();
          Navigator.of(context).pop();
        }
      });
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    // Disable secure screen when leaving the ephemeral media viewer
    ScreenSecurityService.disableSecureScreen();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final mediaUrl = widget.message.imageUrl;

    final progress = _totalMs > 0 ? (_remainingMs / _totalMs).clamp(0.0, 1.0) : 1.0;

    return PopScope(
      canPop: true,
      child: Scaffold(
        backgroundColor: AppColors.bgDark,
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Media Content
              Center(
                child: mediaUrl != null && mediaUrl.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: mediaUrl,
                        fit: BoxFit.contain,
                        placeholder: (ctx, _) => const Center(
                          child: CupertinoActivityIndicator(color: AppColors.textOnDark),
                        ),
                        errorWidget: (ctx, _, error) => const Center(
                          child: Icon(
                            CupertinoIcons.exclamationmark_circle,
                            color: AppColors.textSecondaryDark,
                            size: 48,
                          ),
                        ),
                      )
                    : const Center(
                        child: Icon(
                          CupertinoIcons.photo,
                          color: AppColors.textTertiaryDark,
                          size: 64,
                        ),
                      ),
              ),

              // TOP HEADER & TIMED BAR
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: Column(
                  children: [
                    if (_totalMs > 0)
                      LinearProgressIndicator(
                        value: progress,
                        backgroundColor: AppColors.textOnDark.withValues(alpha: 0.24),
                        valueColor: AlwaysStoppedAnimation<Color>(
                          progress < 0.25 ? AppColors.error : AppColors.primary,
                        ),
                        minHeight: 4,
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.sm,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            icon: const Icon(
                              CupertinoIcons.xmark_circle_fill,
                              color: AppColors.textSecondaryDark,
                              size: 28,
                            ),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.overlayMid,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.textOnDark.withValues(alpha: 0.24)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  widget.message.isViewOnce
                                      ? CupertinoIcons.viewfinder_circle_fill
                                      : CupertinoIcons.timer,
                                  size: 16,
                                  color: AppColors.primary,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  _isSender
                                      ? (widget.message.isViewOnce
                                          ? 'Sent: View Once'
                                          : 'Sent: ${widget.message.ephemeralSeconds}s')
                                      : (widget.message.isViewOnce
                                          ? t.viewOnce
                                          : '${(_remainingMs / 1000).ceil()}s'),
                                  style: const TextStyle(
                                    color: AppColors.textOnDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // BOTTOM INSTRUCTION BANNER
              Positioned(
                bottom: 16,
                left: 16,
                right: 16,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.overlayMid,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          CupertinoIcons.lock_shield_fill,
                          color: AppColors.textSecondaryDark,
                          size: 14,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          widget.message.isViewOnce
                              ? 'View once photo • Disappears on close'
                              : 'Ephemeral photo • Disappears in ${widget.message.ephemeralSeconds}s',
                          style: const TextStyle(
                            color: AppColors.textSecondaryDark,
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
