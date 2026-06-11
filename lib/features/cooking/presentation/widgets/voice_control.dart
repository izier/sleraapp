import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

import '../../../../../app/theme/tokens/app_radius.dart';
import '../../../../../app/theme/tokens/app_spacing.dart';
import '../../../../../app/theme/tokens/app_typography.dart';
import '../../../../../core/utils/logger.dart';
import '../../../../../l10n/app_localizations.dart';

enum VoiceCommandAction {
  nextStep,
  previousStep,
  openIngredients,
  closeIngredients,
  scrollIngredientsDown,
  scrollIngredientsUp,
  startTimer,
  pauseTimer,
  resumeTimer,
  restartTimer,
  nextMedia,
  previousMedia,
  playVideo,
  pauseVideo,
  scrollStepDown,
  scrollStepUp,
}

String cookingVoiceLocaleId(String languageCode) {
  final normalized = languageCode.trim().replaceAll('-', '_').toLowerCase();
  if (normalized.startsWith('id')) return 'id_ID';
  if (normalized.startsWith('en')) return 'en_US';
  return 'en_US';
}

VoiceCommandAction? cookingVoiceCommandForWords(
  String words, {
  required String languageCode,
}) {
  final cleanWords = words.trim().toLowerCase();
  if (cleanWords.isEmpty) return null;

  final isIndonesian = languageCode.trim().toLowerCase().startsWith('id');
  if (isIndonesian) {
    if (cleanWords.contains('media berikutnya') ||
        cleanWords.contains('gambar berikutnya') ||
        cleanWords.contains('video berikutnya') ||
        cleanWords.contains('foto berikutnya') ||
        cleanWords.contains('media selanjutnya') ||
        cleanWords.contains('gambar selanjutnya') ||
        cleanWords.contains('media depan') ||
        cleanWords.contains('media maju') ||
        cleanWords.contains('foto depan') ||
        cleanWords.contains('gambar depan') ||
        cleanWords.contains('video depan')) {
      return VoiceCommandAction.nextMedia;
    }
    if (cleanWords.contains('media sebelumnya') ||
        cleanWords.contains('gambar sebelumnya') ||
        cleanWords.contains('video sebelumnya') ||
        cleanWords.contains('foto sebelumnya') ||
        cleanWords.contains('media mundur') ||
        cleanWords.contains('media belakang') ||
        cleanWords.contains('foto belakang') ||
        cleanWords.contains('gambar belakang') ||
        cleanWords.contains('video belakang')) {
      return VoiceCommandAction.previousMedia;
    }
    if (cleanWords.contains('putar video') ||
        cleanWords.contains('mainkan video') ||
        cleanWords.contains('putar media') ||
        cleanWords.contains('mainkan media') ||
        cleanWords.contains('jalankan video') ||
        cleanWords.contains('putar') ||
        cleanWords.contains('mainkan')) {
      return VoiceCommandAction.playVideo;
    }
    if (cleanWords.contains('jeda video') ||
        cleanWords.contains('hentikan video') ||
        cleanWords.contains('jeda media') ||
        cleanWords.contains('hentikan media') ||
        cleanWords.contains('pause video') ||
        cleanWords.contains('stop video')) {
      return VoiceCommandAction.pauseVideo;
    }
    if (cleanWords.contains('restart timer') ||
        cleanWords.contains('ulang timer') ||
        cleanWords.contains('ulangi timer') ||
        cleanWords.contains('reset timer') ||
        cleanWords.contains('ulangi') ||
        cleanWords.contains('ulang') ||
        cleanWords.contains('reset')) {
      return VoiceCommandAction.restartTimer;
    }
    if (cleanWords.contains('pause timer') ||
        cleanWords.contains('jeda timer') ||
        cleanWords.contains('jeda') ||
        cleanWords.contains('pause') ||
        cleanWords.contains('stop timer')) {
      return VoiceCommandAction.pauseTimer;
    }
    if (cleanWords.contains('lanjutkan timer') ||
        cleanWords.contains('resume timer') ||
        cleanWords.contains('lanjutkan')) {
      return VoiceCommandAction.resumeTimer;
    }
    if (cleanWords.contains('mulai timer') ||
        cleanWords.contains('start timer') ||
        cleanWords.contains('jalankan timer') ||
        cleanWords.contains('mulai') ||
        cleanWords.contains('start') ||
        cleanWords.contains('jalankan')) {
      return VoiceCommandAction.startTimer;
    }
    if (cleanWords.contains('scroll bahan') ||
        cleanWords.contains('scroll daftar') ||
        cleanWords.contains('geser bahan') ||
        cleanWords.contains('geser daftar')) {
      if (cleanWords.contains('atas') || cleanWords.contains('naik')) {
        return VoiceCommandAction.scrollIngredientsUp;
      }
      return VoiceCommandAction.scrollIngredientsDown;
    }
    if (cleanWords.contains('scroll langkah') ||
        cleanWords.contains('scroll instruksi') ||
        cleanWords.contains('geser langkah') ||
        cleanWords.contains('scroll') ||
        cleanWords.contains('geser') ||
        cleanWords.contains('ke bawah') ||
        cleanWords.contains('turun') ||
        cleanWords.contains('bawah')) {
      if (cleanWords.contains('atas') || cleanWords.contains('naik') || cleanWords.contains('ke atas')) {
        return VoiceCommandAction.scrollStepUp;
      }
      return VoiceCommandAction.scrollStepDown;
    }
    if (cleanWords.contains('ke atas') || cleanWords.contains('naik') || cleanWords.contains('atas')) {
      return VoiceCommandAction.scrollStepUp;
    }
    if (cleanWords.contains('ke bawah') || cleanWords.contains('turun') || cleanWords.contains('bawah')) {
      return VoiceCommandAction.scrollStepDown;
    }
    if (cleanWords.contains('tutup bahan') ||
        cleanWords.contains('tutup daftar') ||
        cleanWords.contains('sembunyikan bahan') ||
        cleanWords.contains('sembunyikan daftar') ||
        cleanWords.contains('tutup')) {
      return VoiceCommandAction.closeIngredients;
    }
    if (cleanWords.contains('lihat bahan') ||
        cleanWords.contains('buka bahan') ||
        cleanWords.contains('daftar bahan') ||
        cleanWords.contains('tampilkan bahan') ||
        cleanWords.contains('bahan')) {
      return VoiceCommandAction.openIngredients;
    }
    if (cleanWords.contains('kembali') ||
        cleanWords.contains('sebelumnya') ||
        cleanWords.contains('mundur') ||
        cleanWords.contains('langkah sebelumnya')) {
      return VoiceCommandAction.previousStep;
    }
    if (cleanWords.contains('lanjut') ||
        cleanWords.contains('berikutnya') ||
        cleanWords.contains('langkah berikutnya') ||
        cleanWords.contains('selanjutnya')) {
      return VoiceCommandAction.nextStep;
    }
    return null;
  }

  // English
  if (cleanWords.contains('play video') ||
      cleanWords.contains('resume video') ||
      cleanWords.contains('start video') ||
      cleanWords.contains('play media')) {
    return VoiceCommandAction.playVideo;
  }
  if (cleanWords.contains('pause video') ||
      cleanWords.contains('stop video') ||
      cleanWords.contains('pause media')) {
    return VoiceCommandAction.pauseVideo;
  }
  if (cleanWords.contains('next media') ||
      cleanWords.contains('next image') ||
      cleanWords.contains('next video') ||
      cleanWords.contains('next photo') ||
      cleanWords.contains('next picture') ||
      cleanWords.contains('forward media')) {
    return VoiceCommandAction.nextMedia;
  }
  if (cleanWords.contains('previous media') ||
      cleanWords.contains('previous image') ||
      cleanWords.contains('previous video') ||
      cleanWords.contains('previous photo') ||
      cleanWords.contains('previous picture') ||
      cleanWords.contains('back media')) {
    return VoiceCommandAction.previousMedia;
  }
  if (cleanWords.contains('restart timer') ||
      cleanWords.contains('reset timer') ||
      cleanWords.contains('restart') ||
      cleanWords.contains('reset')) {
    return VoiceCommandAction.restartTimer;
  }
  if (cleanWords.contains('pause timer') ||
      cleanWords.contains('pause') ||
      cleanWords.contains('stop timer') ||
      cleanWords.contains('stop')) {
    return VoiceCommandAction.pauseTimer;
  }
  if (cleanWords.contains('resume timer') ||
      cleanWords.contains('resume') ||
      cleanWords.contains('continue timer')) {
    return VoiceCommandAction.resumeTimer;
  }
  if (cleanWords.contains('start timer') ||
      cleanWords.contains('start') ||
      cleanWords.contains('begin timer') ||
      cleanWords.contains('begin') ||
      cleanWords.contains('play timer') ||
      cleanWords.contains('play')) {
    return VoiceCommandAction.startTimer;
  }
  if (cleanWords.contains('back') ||
      cleanWords.contains('previous') ||
      cleanWords.contains('go back') ||
      cleanWords.contains('previous step') ||
      cleanWords.contains('last step') ||
      cleanWords.contains('last')) {
    return VoiceCommandAction.previousStep;
  }
  if (cleanWords.contains('next') ||
      cleanWords.contains('next step') ||
      cleanWords.contains('forward') ||
      cleanWords.contains('go forward') ||
      cleanWords.contains('continue')) {
    return VoiceCommandAction.nextStep;
  }
  if (cleanWords.contains('scroll list') ||
      cleanWords.contains('scroll ingredients') ||
      cleanWords.contains('ingredients list') ||
      cleanWords.contains('list down') ||
      cleanWords.contains('list up')) {
    if (cleanWords.contains('up')) {
      return VoiceCommandAction.scrollIngredientsUp;
    }
    return VoiceCommandAction.scrollIngredientsDown;
  }
  if (cleanWords.contains('scroll step') ||
      cleanWords.contains('scroll instruction') ||
      cleanWords.contains('step down') ||
      cleanWords.contains('step up') ||
      cleanWords.contains('scroll text') ||
      cleanWords.contains('scroll') ||
      cleanWords.contains('down') ||
      cleanWords.contains('up') ||
      cleanWords.contains('move up') ||
      cleanWords.contains('move down') ||
      cleanWords.contains('go up') ||
      cleanWords.contains('go down')) {
    if (cleanWords.contains('up') || cleanWords.contains('go up') || cleanWords.contains('move up')) {
      return VoiceCommandAction.scrollStepUp;
    }
    return VoiceCommandAction.scrollStepDown;
  }
  if (cleanWords.contains('hide ingredients') ||
      cleanWords.contains('close ingredients') ||
      cleanWords.contains('hide list') ||
      cleanWords.contains('close list') ||
      cleanWords.contains('hide') ||
      cleanWords.contains('close')) {
    return VoiceCommandAction.closeIngredients;
  }
  if (cleanWords.contains('show ingredients') ||
      cleanWords.contains('open ingredients') ||
      cleanWords.contains('ingredients list') ||
      cleanWords.contains('view ingredients') ||
      cleanWords.contains('ingredients')) {
    return VoiceCommandAction.openIngredients;
  }
  if (cleanWords.contains('back') ||
      cleanWords.contains('previous') ||
      cleanWords.contains('go back') ||
      cleanWords.contains('previous step') ||
      cleanWords.contains('last step') ||
      cleanWords.contains('last')) {
    return VoiceCommandAction.previousStep;
  }
  if (cleanWords.contains('next') ||
      cleanWords.contains('next step') ||
      cleanWords.contains('forward') ||
      cleanWords.contains('go forward') ||
      cleanWords.contains('continue')) {
    return VoiceCommandAction.nextStep;
  }
  return null;
}

bool isRepeatedCookingVoiceCommand({
  required String words,
  required VoiceCommandAction action,
  required String? lastWords,
  required VoiceCommandAction? lastAction,
  required DateTime? lastTriggeredAt,
  required DateTime now,
  Duration cooldown = const Duration(milliseconds: 1800),
}) {
  if (lastWords == null || lastTriggeredAt == null || lastAction == null) {
    return false;
  }

  return lastAction == action &&
      lastWords == words &&
      now.difference(lastTriggeredAt) < cooldown;
}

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
  static const _restartAfterCommandDelay = Duration(milliseconds: 650);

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
          if (value == 'notListening' &&
              _isListening &&
              mounted &&
              _restartAttempts < _maxRestartAttempts) {
            _restartAttempts += 1;
            _startListening(resetRestartAttempts: false);
          }
        },
        onError: (value) {
          Logger.error('STT Error', value);
          if (_isListening &&
              mounted &&
              _restartAttempts < _maxRestartAttempts) {
            _restartAttempts += 1;
            _startListening(resetRestartAttempts: false);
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

    final action = cookingVoiceCommandForWords(
      cleanWords,
      languageCode: widget.languageCode,
    );
    if (action == null) return;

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
    }
  }

  void _triggerAction(VoidCallback callback) {
    callback();
    _restartAttempts = 0;
    _isListening = false;
    _restartTimer?.cancel();
    unawaited(_speech.stop());
    _restartTimer = Timer(_restartAfterCommandDelay, () {
      if (mounted && _speechEnabled) {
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
            color: Colors.transparent,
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
                    boxShadow: const [
                      BoxShadow(
                        color: Colors.black12,
                        blurRadius: 4,
                        offset: Offset(0, 2),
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
