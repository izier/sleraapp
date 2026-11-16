import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../../../app/config/feature_flags.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../widgets/ephemeral_media_picker_sheet.dart';

class EditedVideoResult {
  const EditedVideoResult({
    required this.filePath,
    this.thumbnailPath,
    this.isMuted = false,
    this.startSeconds = 0.0,
    this.endSeconds,
    this.isViewOnce = false,
    this.ephemeralSeconds,
  });

  final String filePath;
  final String? thumbnailPath;
  final bool isMuted;
  final double startSeconds;
  final double? endSeconds;
  final bool isViewOnce;
  final int? ephemeralSeconds;
}

class ChatVideoEditorPage extends StatefulWidget {
  const ChatVideoEditorPage({
    super.key,
    required this.videoFile,
    this.initialIsMuted = false,
    this.initialIsViewOnce = false,
    this.initialEphemeralSeconds,
  });

  final File videoFile;
  final bool initialIsMuted;
  final bool initialIsViewOnce;
  final int? initialEphemeralSeconds;

  @override
  State<ChatVideoEditorPage> createState() => _ChatVideoEditorPageState();
}

class _ChatVideoEditorPageState extends State<ChatVideoEditorPage> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _isPlaying = false;
  bool _isMuted = false;

  double _totalDurationSeconds = 0.0;
  double _startSeconds = 0.0;
  double _endSeconds = 0.0;

  bool _isViewOnce = false;
  int? _ephemeralSeconds;

  @override
  void initState() {
    super.initState();
    _isMuted = widget.initialIsMuted;
    _isViewOnce = widget.initialIsViewOnce;
    _ephemeralSeconds = widget.initialEphemeralSeconds;

    _initVideo();
  }

  Future<void> _initVideo() async {
    _controller = VideoPlayerController.file(widget.videoFile);
    try {
      await _controller.initialize();
      _totalDurationSeconds = _controller.value.duration.inMilliseconds / 1000.0;
      _endSeconds = _totalDurationSeconds;
      await _controller.setVolume(_isMuted ? 0.0 : 1.0);
      await _controller.setLooping(false);

      _controller.addListener(_videoListener);

      if (mounted) {
        setState(() {
          _isInitialized = true;
          _isPlaying = true;
        });
        _controller.play();
      }
    } catch (e) {
      debugPrint('[ChatVideoEditorPage] Error initializing video: $e');
    }
  }

  void _videoListener() {
    if (!mounted || !_isInitialized) return;

    final currentSec = _controller.value.position.inMilliseconds / 1000.0;

    // Loop within trimmed range
    if (currentSec >= _endSeconds || currentSec < _startSeconds) {
      _controller.seekTo(Duration(milliseconds: (_startSeconds * 1000).toInt()));
      if (_isPlaying) _controller.play();
    }

    final isPlaying = _controller.value.isPlaying;
    if (isPlaying != _isPlaying) {
      setState(() => _isPlaying = isPlaying);
    }
  }

  @override
  void dispose() {
    _controller.removeListener(_videoListener);
    _controller.dispose();
    super.dispose();
  }

  void _togglePlayPause() {
    if (!_isInitialized) return;
    if (_isPlaying) {
      _controller.pause();
    } else {
      _controller.play();
    }
    setState(() => _isPlaying = !_isPlaying);
  }

  void _toggleMute() {
    setState(() {
      _isMuted = !_isMuted;
      _controller.setVolume(_isMuted ? 0.0 : 1.0);
    });
  }

  void _adjustStart(double delta) {
    final newStart = (_startSeconds + delta).clamp(0.0, _endSeconds - 0.5);
    setState(() => _startSeconds = newStart);
    _controller.seekTo(Duration(milliseconds: (newStart * 1000).toInt()));
  }

  void _adjustEnd(double delta) {
    final newEnd = (_endSeconds + delta).clamp(_startSeconds + 0.5, _totalDurationSeconds);
    setState(() => _endSeconds = newEnd);
    _controller.seekTo(Duration(milliseconds: (newEnd * 1000).toInt()));
  }

  void _showEphemeralSheet() {
    EphemeralMediaPickerSheet.show(
      context,
      isViewOnce: _isViewOnce,
      ephemeralSeconds: _ephemeralSeconds,
      onSelected: (viewOnce, seconds) {
        setState(() {
          _isViewOnce = viewOnce;
          _ephemeralSeconds = seconds;
        });
      },
    );
  }

  void _onDone() {
    final result = EditedVideoResult(
      filePath: widget.videoFile.path,
      isMuted: _isMuted,
      startSeconds: _startSeconds,
      endSeconds: _endSeconds < _totalDurationSeconds ? _endSeconds : null,
      isViewOnce: _isViewOnce,
      ephemeralSeconds: _ephemeralSeconds,
    );
    Navigator.of(context).pop(result);
  }

  String _formatDuration(double seconds, {bool showTenths = false}) {
    final s = seconds.floor();
    final mins = s ~/ 60;
    final remSecs = s % 60;
    if (showTenths) {
      final tenths = ((seconds - s) * 10).floor();
      return '${mins.toString().padLeft(2, '0')}:${remSecs.toString().padLeft(2, '0')}.$tenths';
    }
    return '${mins.toString().padLeft(2, '0')}:${remSecs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: Stack(
        children: [
          // Main Centered Aspect-Fitted Video Preview Player
          Center(
            child: _isInitialized
                ? GestureDetector(
                    onTap: _togglePlayPause,
                    child: Hero(
                      tag: 'video_${widget.videoFile.path}',
                      child: AspectRatio(
                        aspectRatio: _controller.value.aspectRatio,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            VideoPlayer(_controller),
                            if (!_isPlaying)
                              Container(
                                padding: const EdgeInsets.all(AppSpacing.lg),
                                decoration: const BoxDecoration(
                                  color: AppColors.overlayMid,
                                  shape: BoxShape.circle,
                                ),
                                child: const AppIcon(
                                  AppIcons.play,
                                  selected: true,
                                  color: AppColors.textOnDark,
                                  size: 40,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  )
                : const Center(child: AppleLoadingIndicator(size: 32)),
          ),

          // Top Glassmorphic Navigation & Tool Bar
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.md,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [AppColors.overlayDark, AppColors.transparent],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  SleraIconButton.ghost(
                    appIcon: AppIcons.close,
                    iconColor: AppColors.textOnDark,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  Row(
                    children: [
                      // Sound / Mute Toggle Button
                      SleraIconButton.ghost(
                        appIcon: _isMuted ? AppIcons.volumeOff : AppIcons.volumeOn,
                        selected: true,
                        iconColor: _isMuted ? AppColors.warning : AppColors.textOnDark,
                        tooltip: _isMuted ? t.chatMuted : t.chatMute,
                        onPressed: _toggleMute,
                      ),
                      const SizedBox(width: AppSpacing.sm),

                      if (FeatureFlags.enableEphemeralChatMedia) ...[
                        // Ephemeral Toggle Button
                        EphemeralMediaButton(
                          isViewOnce: _isViewOnce,
                          ephemeralSeconds: _ephemeralSeconds,
                          onTap: _showEphemeralSheet,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                      ],

                      // Done / Confirm Button
                      SleraIconButton.filled(
                        appIcon: AppIcons.check,
                        color: AppColors.primary,
                        iconColor: AppColors.textOnPrimary,
                        onPressed: _isInitialized ? _onDone : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Bottom Trimming & Scrubber Bar with Precision Controls
          if (_isInitialized && _totalDurationSeconds > 0.5)
            Positioned(
              bottom: AppSpacing.lg,
              left: AppSpacing.md,
              right: AppSpacing.md,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.md,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surfaceDark.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(AppRadius.xl),
                  border: Border.all(color: AppColors.textOnDark.withValues(alpha: 0.12)),
                  boxShadow: const [
                    BoxShadow(
                      color: AppColors.overlayMid,
                      blurRadius: 16,
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.content_cut_rounded,
                              color: AppColors.primary,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              t.chatTrimVideo,
                              style: AppTypography.subheadlineEmphasized.copyWith(
                                color: AppColors.textOnDark,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${_formatDuration(_startSeconds, showTenths: true)} - ${_formatDuration(_endSeconds, showTenths: true)} (${_formatDuration(_endSeconds - _startSeconds, showTenths: true)})',
                          style: AppTypography.caption1.copyWith(
                            color: AppColors.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                      const SizedBox(height: AppSpacing.sm),

                      RangeSlider(
                        values: RangeValues(_startSeconds, _endSeconds),
                        min: 0.0,
                        max: _totalDurationSeconds,
                        activeColor: AppColors.primary,
                        inactiveColor: AppColors.textOnDark.withValues(alpha: 0.24),
                        onChanged: (RangeValues values) {
                          if (values.end - values.start < 0.5) return;
                          setState(() {
                            _startSeconds = values.start;
                            _endSeconds = values.end;
                          });
                          _controller.seekTo(
                            Duration(milliseconds: (_startSeconds * 1000).toInt()),
                          );
                        },
                      ),

                      // Precision step buttons (-0.1s / +0.1s for start and end points)
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          // Start point fine control
                          Row(
                            children: [
                              _StepButton(
                                label: '-0.1s',
                                onTap: () => _adjustStart(-0.1),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                t.startTimeLabel(_formatDuration(_startSeconds, showTenths: true)),
                                style: AppTypography.caption2.copyWith(
                                  color: AppColors.textSecondaryDark,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              _StepButton(
                                label: '+0.1s',
                                onTap: () => _adjustStart(0.1),
                              ),
                            ],
                          ),

                          // End point fine control
                          Row(
                            children: [
                              _StepButton(
                                label: '-0.1s',
                                onTap: () => _adjustEnd(-0.1),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                t.endTimeLabel(_formatDuration(_endSeconds, showTenths: true)),
                                style: AppTypography.caption2.copyWith(
                                  color: AppColors.textSecondaryDark,
                                ),
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              _StepButton(
                                label: '+0.1s',
                                onTap: () => _adjustEnd(0.1),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
    );
  }
}

class _StepButton extends StatelessWidget {
  const _StepButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.textOnDark.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppColors.textOnDark.withValues(alpha: 0.24), width: 0.8),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: AppColors.textOnDark,
            fontSize: 10,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
