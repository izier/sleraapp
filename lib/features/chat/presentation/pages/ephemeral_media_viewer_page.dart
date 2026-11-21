import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/security/screen_security_service.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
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
  final ValueNotifier<int> _remainingMsNotifier = ValueNotifier<int>(0);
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
        _remainingMsNotifier.value = _totalMs;
        _startCountdown();
      }
    }
  }

  void _startCountdown() {
    _countdownTimer = Timer.periodic(const Duration(milliseconds: 50), (timer) {
      if (!mounted) return;
      final nextRemaining = _remainingMsNotifier.value - 50;
      _remainingMsNotifier.value = nextRemaining;
      if (nextRemaining <= 0) {
        _countdownTimer?.cancel();
        Navigator.of(context).pop();
      }
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _remainingMsNotifier.dispose();
    // Disable secure screen when leaving the ephemeral media viewer
    ScreenSecurityService.disableSecureScreen();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final mediaUrl = widget.message.imageUrl;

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
                          child: AppleLoadingIndicator(
                            size: 28,
                            color: AppColors.textOnDark,
                          ),
                        ),
                        errorWidget: (ctx, _, error) => const Center(
                          child: AppIcon(
                            AppIcons.error,
                            color: AppColors.textSecondaryDark,
                            size: 48,
                          ),
                        ),
                      )
                    : const Center(
                        child: AppIcon(
                          AppIcons.gallery,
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
                      ValueListenableBuilder<int>(
                        valueListenable: _remainingMsNotifier,
                        builder: (context, remainingMs, _) {
                          final progress = (remainingMs / _totalMs).clamp(
                            0.0,
                            1.0,
                          );
                          return LinearProgressIndicator(
                            value: progress,
                            backgroundColor: AppColors.textOnDark.withValues(
                              alpha: 0.24,
                            ),
                            valueColor: AlwaysStoppedAnimation<Color>(
                              progress < 0.25
                                  ? AppColors.error
                                  : AppColors.primary,
                            ),
                            minHeight: 4,
                          );
                        },
                      ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenPadding,
                        vertical: AppSpacing.sm,
                      ),
                      child: Row(
                        children: [
                          SleraIconButton.tonal(
                            appIcon: AppIcons.close,
                            iconColor: AppColors.textOnDark,
                            color: AppColors.overlayMid,
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.sm,
                              vertical: AppSpacing.xs,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.overlayMid,
                              borderRadius: AppRadius.pillRadius,
                              border: Border.all(
                                color: AppColors.textOnDark.withValues(
                                  alpha: 0.24,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (widget.message.isViewOnce)
                                  const AppIcon(
                                    AppIcons.viewfinder,
                                    size: AppIconSize.inline,
                                    color: AppColors.primaryTextDark,
                                  )
                                else
                                  const AppIcon(
                                    AppIcons.timer,
                                    size: AppIconSize.inline,
                                    color: AppColors.primaryTextDark,
                                  ),
                                const SizedBox(width: AppSpacing.xs),
                                if (_isSender || widget.message.isViewOnce)
                                  Text(
                                    _isSender
                                        ? (widget.message.isViewOnce
                                              ? 'Sent: View Once'
                                              : 'Sent: ${widget.message.ephemeralSeconds}s')
                                        : t.viewOnce,
                                    style: AppTypography.caption1Emphasized
                                        .copyWith(color: AppColors.textOnDark)
                                        .tabularFigures(),
                                  )
                                else
                                  ValueListenableBuilder<int>(
                                    valueListenable: _remainingMsNotifier,
                                    builder: (context, remainingMs, _) => Text(
                                      '${(remainingMs / 1000).ceil()}s',
                                      style: AppTypography.caption1Emphasized
                                          .copyWith(color: AppColors.textOnDark)
                                          .tabularFigures(),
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
                bottom: AppSpacing.lg,
                left: AppSpacing.lg,
                right: AppSpacing.lg,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                      vertical: AppSpacing.xs6,
                    ),
                    decoration: const BoxDecoration(
                      color: AppColors.overlayMid,
                      borderRadius: AppRadius.pillRadius,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const AppIcon(
                          AppIcons.lockShield,
                          selected: true,
                          color: AppColors.textSecondaryDark,
                          size: AppIconSize.xs,
                        ),
                        const SizedBox(width: AppSpacing.xs6),
                        Flexible(
                          child: Text(
                            widget.message.isViewOnce
                                ? 'View once photo • Disappears on close'
                                : 'Ephemeral photo • Disappears in ${widget.message.ephemeralSeconds}s',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.caption2.copyWith(
                              color: AppColors.textSecondaryDark,
                            ),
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
