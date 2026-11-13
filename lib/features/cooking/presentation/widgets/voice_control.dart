import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_typography.dart';
import '../../../../../core/utils/logger.dart';
import '../../../../../l10n/app_localizations.dart';
import '../../domain/services/cooking_voice_command_parser.dart';
import 'cooking_voice_commands_help_sheet.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';

export '../../domain/services/cooking_voice_command_parser.dart';

class VoiceControl extends StatefulWidget {
  const VoiceControl({
    super.key,
    required this.onNextStep,
    required this.onPreviousStep,
    required this.onOpenIngredients,
    required this.onCloseIngredients,
    required this.onScrollIngredientsDown,
    required this.onScrollIngredientsUp,
    required this.onStartTimer,
    required this.onPauseTimer,
    required this.onResumeTimer,
    required this.onRestartTimer,
    required this.onScrollStepDown,
    required this.onScrollStepUp,
    required this.onNextMedia,
    required this.onPreviousMedia,
    required this.onPlayVideo,
    required this.onPauseVideo,
    required this.onCommand,
    required this.languageCode,
  });

  final VoidCallback onNextStep;
  final VoidCallback onPreviousStep;
  final VoidCallback onOpenIngredients;
  final VoidCallback onCloseIngredients;
  final VoidCallback onScrollIngredientsDown;
  final VoidCallback onScrollIngredientsUp;
  final VoidCallback onStartTimer;
  final VoidCallback onPauseTimer;
  final VoidCallback onResumeTimer;
  final VoidCallback onRestartTimer;
  final VoidCallback onScrollStepDown;
  final VoidCallback onScrollStepUp;
  final VoidCallback onNextMedia;
  final VoidCallback onPreviousMedia;
  final VoidCallback onPlayVideo;
  final VoidCallback onPauseVideo;
  final ValueChanged<CookingVoiceCommand> onCommand;
  final String languageCode;

  @override
  State<VoiceControl> createState() => _VoiceControlState();
}

class _VoiceControlState extends State<VoiceControl> {
  final SpeechToText _speech = SpeechToText();
  bool _speechEnabled = false;
  bool _permissionDenied = false;
  bool _isListening = false;
  String _lastWords = '';
  String? _lastCommandWords;
  VoiceCommandAction? _lastCommandAction;
  DateTime? _lastCommandAt;
  Timer? _restartTimer;
  int _restartAttempts = 0;

  static const _maxRestartAttempts = 2;

  @override
  void initState() {
    super.initState();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        if (mounted) {
          setState(() => _permissionDenied = true);
        }
        return;
      }

      final initialized = await _speech.initialize(
        onStatus: (value) {
          Logger.log('STT Status: $value');
          if (value == 'listening') {
            _restartAttempts = 0;
          }
          if (value == 'notListening' && _isListening && mounted) {
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted && _isListening) {
                _startListening(resetRestartAttempts: false);
              }
            });
          }
        },
        onError: (value) {
          Logger.error('STT Error', value);
          if (_isListening &&
              mounted &&
              _restartAttempts < _maxRestartAttempts) {
            _restartAttempts += 1;
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted && _isListening) {
                _startListening(resetRestartAttempts: false);
              }
            });
          }
        },
      );

      if (mounted) {
        setState(() {
          _speechEnabled = initialized;
          _permissionDenied = false;
        });
        if (initialized) {
          _startListening();
        }
      }
    } catch (e, st) {
      Logger.error('STT Init Exception', e, st);
    }
  }

  Future<void> _startListening({bool resetRestartAttempts = true}) async {
    if (!_speechEnabled || !mounted || _speech.isListening) return;
    _isListening = true;
    if (resetRestartAttempts) {
      _restartAttempts = 0;
    }
    _lastWords = '';
    await _speech.listen(
      onResult: (result) {
        if (mounted) {
          _processWords(result.recognizedWords);
        }
      },
      listenOptions: SpeechListenOptions(
        localeId: cookingVoiceLocaleId(widget.languageCode),
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 5),
        cancelOnError: false,
      ),
    );
    if (mounted) {
      setState(() {});
    }
  }

  void _processWords(String words) {
    final cleanWords = words.trim().toLowerCase();
    if (cleanWords.isEmpty || cleanWords == _lastWords) return;
    _lastWords = cleanWords;

    final command = parseCookingVoiceCommand(
      cleanWords,
      languageCode: widget.languageCode,
    );
    if (command == null) return;
    final action = command.action;

    final now = DateTime.now();
    if (isRepeatedCookingVoiceCommand(
      words: cleanWords,
      action: action,
      lastWords: _lastCommandWords,
      lastAction: _lastCommandAction,
      lastTriggeredAt: _lastCommandAt,
      now: now,
    )) {
      return;
    }

    _lastCommandWords = cleanWords;
    _lastCommandAction = action;
    _lastCommandAt = now;
    widget.onCommand(command);

    switch (action) {
      case VoiceCommandAction.nextStep:
        _triggerAction(widget.onNextStep);
      case VoiceCommandAction.previousStep:
        _triggerAction(widget.onPreviousStep);
      case VoiceCommandAction.openIngredients:
        _triggerAction(widget.onOpenIngredients);
      case VoiceCommandAction.closeIngredients:
        _triggerAction(widget.onCloseIngredients);
      case VoiceCommandAction.scrollIngredientsDown:
        _triggerAction(widget.onScrollIngredientsDown);
      case VoiceCommandAction.scrollIngredientsUp:
        _triggerAction(widget.onScrollIngredientsUp);
      case VoiceCommandAction.startTimer:
        _triggerAction(widget.onStartTimer);
      case VoiceCommandAction.pauseTimer:
        _triggerAction(widget.onPauseTimer);
      case VoiceCommandAction.resumeTimer:
        _triggerAction(widget.onResumeTimer);
      case VoiceCommandAction.restartTimer:
        _triggerAction(widget.onRestartTimer);
      case VoiceCommandAction.scrollStepDown:
        _triggerAction(widget.onScrollStepDown);
      case VoiceCommandAction.scrollStepUp:
        _triggerAction(widget.onScrollStepUp);
      case VoiceCommandAction.nextMedia:
        _triggerAction(widget.onNextMedia);
      case VoiceCommandAction.previousMedia:
        _triggerAction(widget.onPreviousMedia);
      case VoiceCommandAction.playVideo:
        _triggerAction(widget.onPlayVideo);
      case VoiceCommandAction.pauseVideo:
        _triggerAction(widget.onPauseVideo);
      case VoiceCommandAction.stopListening:
        _stopListening();
      case VoiceCommandAction.repeatStep:
      case VoiceCommandAction.readCurrentStep:
      case VoiceCommandAction.readIngredients:
      case VoiceCommandAction.goToStep:
      case VoiceCommandAction.stopTimer:
      case VoiceCommandAction.timerRemaining:
      case VoiceCommandAction.addTimerTime:
      case VoiceCommandAction.explainStep:
      case VoiceCommandAction.substitutionHelp:
      case VoiceCommandAction.scaleServings:
      case VoiceCommandAction.reduceSpice:
      case VoiceCommandAction.addToShopping:
      case VoiceCommandAction.markIngredientUsed:
      case VoiceCommandAction.saveLeftovers:
      case VoiceCommandAction.cancelCommand:
      case VoiceCommandAction.undoCommand:
      case VoiceCommandAction.whatHeard:
      case VoiceCommandAction.repeatLastResponse:
      case VoiceCommandAction.voiceHelp:
      case VoiceCommandAction.tasteRescue:
        break;
    }
  }

  void _stopListening() {
    _restartTimer?.cancel();
    _isListening = false;
    unawaited(_speech.stop());
    if (mounted) {
      setState(() {});
    }
  }

  void _triggerAction(VoidCallback callback) {
    callback();
    _restartAttempts = 0;
    _restartTimer?.cancel();
    unawaited(_speech.stop());
    _restartTimer = Timer(const Duration(milliseconds: 1500), () {
      if (mounted && _speechEnabled && _isListening && !_speech.isListening) {
        unawaited(_startListening());
      }
    });
  }

  Future<void> _handleTap() async {
    if (_permissionDenied) {
      await openAppSettings();
      return;
    }
    if (!_speechEnabled) {
      await _initSpeech();
      return;
    }
    if (!_speech.isListening) {
      await _startListening();
    }
  }

  void _showHelpSheet(BuildContext context) {
    CookingVoiceCommandsHelpSheet.show(context, widget.languageCode);
  }

  @override
  void dispose() {
    _isListening = false;
    _restartTimer?.cancel();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    Color bgColor;
    Color textColor;
    IconData icon;
    String statusText;

    if (_permissionDenied) {
      bgColor = theme.colorScheme.errorContainer;
      textColor = theme.colorScheme.onErrorContainer;
      icon = CupertinoIcons.mic_slash_fill;
      statusText = t.voiceControlPermissionDenied;
    } else if (!_speechEnabled) {
      bgColor = theme.colorScheme.surfaceContainerHighest;
      textColor = theme.colorScheme.onSurfaceVariant;
      icon = CupertinoIcons.mic_fill;
      statusText = t.voiceControlInitializing;
    } else if (_speech.isListening) {
      bgColor = theme.colorScheme.primaryContainer;
      textColor = theme.colorScheme.onPrimaryContainer;
      icon = CupertinoIcons.mic_fill;
      statusText = t.voiceControlListening;
    } else {
      bgColor = theme.colorScheme.surfaceContainerHighest;
      textColor = theme.colorScheme.onSurfaceVariant;
      icon = CupertinoIcons.mic_slash;
      statusText = t.voiceControlTapToResume;
    }

    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: AppSpacing.sm),
          child: Material(
            color: AppColors.transparent,
            child: Semantics(
              button: true,
              label: statusText,
              child: GestureDetector(
                onTap: _handleTap,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 320),
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                    vertical: AppSpacing.xs,
                  ),
                  decoration: BoxDecoration(
                    color: bgColor,
                    borderRadius: AppRadius.pillRadius,
                    boxShadow: [
                      BoxShadow(
                        color: theme.shadowColor.withValues(alpha: 0.12),
                        blurRadius: 4,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 16, color: textColor),
                      const SizedBox(width: AppSpacing.xs),
                      Flexible(
                        child: Text(
                          statusText,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.caption1.copyWith(
                            color: textColor,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () => _showHelpSheet(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: Icon(
                            CupertinoIcons.question_circle,
                            size: 16,
                            color: textColor.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
