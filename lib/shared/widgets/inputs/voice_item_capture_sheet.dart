import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_theme_extension.dart';
import '../../../app/theme/tokens/app_radius.dart';
import '../../../app/theme/tokens/app_spacing.dart';
import '../../../app/theme/tokens/app_typography.dart';
import '../../../core/feature_flags/app_features.dart';
import '../../../core/utils/logger.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/audio/sound_service.dart';
import '../gates/feature_gate.dart';
import '../modals/app_bottom_sheet.dart';

class VoiceItemCaptureSheet extends ConsumerStatefulWidget {
  const VoiceItemCaptureSheet({super.key, required this.languageCode});

  final String languageCode;

  static Future<String?> show({
    required BuildContext context,
    required String languageCode,
  }) async {
    if (!FeatureGate.checkContextOrPrompt(
      context,
      AppFeature.voiceItemCapture,
    )) {
      return null;
    }
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show<String>(
      context: context,
      title: t.voiceItemTitle,
      useNavbarPadding: true,
      child: VoiceItemCaptureSheet(languageCode: languageCode),
    );
  }

  @override
  ConsumerState<VoiceItemCaptureSheet> createState() => _VoiceItemCaptureSheetState();
}

class _VoiceItemCaptureSheetState extends ConsumerState<VoiceItemCaptureSheet> {
  final SpeechToText _speech = SpeechToText();
  final List<String> _recordedSegments = [];
  String _currentSessionTranscript = '';
  bool _isListening = false;
  bool _isInitializing = true;
  bool _permissionDenied = false;
  bool _speechAvailable = true;
  bool _isListeningIntentionally = false;

  String get _transcript {
    final list = [..._recordedSegments];
    if (_currentSessionTranscript.isNotEmpty) {
      list.add(_processTranscript(_currentSessionTranscript));
    }
    return list.join(', ');
  }

  @override
  void initState() {
    super.initState();
    unawaited(_initAndListen());
  }

  Future<void> _initAndListen() async {
    setState(() {
      _isInitializing = true;
      _permissionDenied = false;
      _speechAvailable = true;
    });

    try {
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        if (!mounted) return;
        setState(() {
          _permissionDenied = true;
          _isInitializing = false;
          _isListening = false;
        });
        return;
      }

      final initialized = await _speech.initialize(
        onStatus: (status) {
          Logger.log('Voice item STT status: $status');
          if (!mounted) return;
          if (status == 'notListening' || status == 'done') {
            _commitCurrentSession();
            setState(() => _isListening = false);
            if (_isListeningIntentionally) {
              Future.delayed(const Duration(milliseconds: 300), () {
                if (mounted && _isListeningIntentionally) {
                  unawaited(_startListening(clearTranscript: false));
                }
              });
            }
          } else if (status == 'listening') {
            setState(() => _isListening = true);
          }
        },
        onError: (error) {
          Logger.error('Voice item STT error', error);
          if (!mounted) return;
          _commitCurrentSession();
          setState(() => _isListening = false);
          if (_isListeningIntentionally) {
            Future.delayed(const Duration(milliseconds: 300), () {
              if (mounted && _isListeningIntentionally) {
                unawaited(_startListening(clearTranscript: false));
              }
            });
          }
        },
      );

      if (!mounted) return;
      if (!initialized) {
        setState(() {
          _speechAvailable = false;
          _isInitializing = false;
          _isListening = false;
        });
        return;
      }

      setState(() {
        _isInitializing = false;
        _isListeningIntentionally = true;
      });
      await _startListening(clearTranscript: false);
    } catch (error, stackTrace) {
      Logger.error('Voice item STT init failed', error, stackTrace);
      if (!mounted) return;
      setState(() {
        _speechAvailable = false;
        _isInitializing = false;
        _isListening = false;
      });
    }
  }

  void _commitWords(String text) {
    final cur = _processTranscript(text.trim());
    if (cur.isNotEmpty) {
      final parts = cur
          .replaceAll(RegExp(r'\s+(?:and|dan)\s+', caseSensitive: false), ',')
          .split(RegExp(r'[,;\n\.]\s*'))
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty);
      _recordedSegments.addAll(parts);
    }
  }

  void _commitCurrentSession() {
    if (_currentSessionTranscript.isNotEmpty) {
      _commitWords(_currentSessionTranscript);
      _currentSessionTranscript = '';
    }
  }

  String _processTranscript(String text) {
    if (text.isEmpty) return '';

    // 1. Replace pauses (represented by multiple spaces, periods, or semicolons) with commas
    String processed = text
        .replaceAll(RegExp(r'\s{2,}'), ', ')
        .replaceAll(RegExp(r'[;\.]\s*'), ', ');

    // 2. Identify numbers or number words (English and Indonesian) and insert a comma before them
    // if they are not already preceded by a comma or start of string.
    final numberPattern = RegExp(
      r'([^,\s]+)\s+\b(one|two|three|four|five|six|seven|eight|nine|ten|satu|dua|tiga|empat|lima|enam|tujuh|delapan|sembilan|sepuluh|\d+)\b',
      caseSensitive: false,
    );

    processed = processed.replaceAllMapped(numberPattern, (match) {
      return '${match.group(1)}, ${match.group(2)}';
    });

    return processed;
  }

  Future<void> _startListening({required bool clearTranscript}) async {
    if (_isInitializing || _permissionDenied || !_speechAvailable) return;
    if (_speech.isListening) return;
    if (clearTranscript) {
      setState(() {
        _recordedSegments.clear();
        _currentSessionTranscript = '';
      });
    }

    _isListeningIntentionally = true;
    ref.read(soundServiceProvider).play(
          SleraSound.voiceMicStart,
          haptic: SleraHaptic.light,
        );
    try {
      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;
          final words = result.recognizedWords.trim();
          if (words.isEmpty) return;

          setState(() {
            if (result.finalResult) {
              // Utterance finalized by recognizer - commit it immediately so next utterance doesn't overwrite it
              _commitWords(words);
              _currentSessionTranscript = '';
            } else {
              // If new phrase does not extend previous session transcript (e.g. mobile STT resets on pause),
              // commit previous session transcript first.
              if (_currentSessionTranscript.isNotEmpty &&
                  !words.toLowerCase().startsWith(_currentSessionTranscript.toLowerCase()) &&
                  !_currentSessionTranscript.toLowerCase().startsWith(words.toLowerCase())) {
                _commitWords(_currentSessionTranscript);
              }
              _currentSessionTranscript = words;
            }
          });
        },
        listenOptions: SpeechListenOptions(
          localeId: _voiceLocaleId(widget.languageCode),
          listenFor: const Duration(seconds: 60),
          pauseFor: const Duration(seconds: 15),
          cancelOnError: false,
          listenMode: ListenMode.dictation,
        ),
      );
    } catch (e, stackTrace) {
      Logger.error('Voice item STT listen failed', e, stackTrace);
    }

    if (mounted) {
      setState(() => _isListening = _speech.isListening);
    }
  }

  Future<void> _stopListening() async {
    _isListeningIntentionally = false;
    ref.read(soundServiceProvider).play(
          SleraSound.voiceMicStop,
          haptic: SleraHaptic.light,
        );
    await _speech.stop();
    _commitCurrentSession();
    if (mounted) {
      setState(() {
        _isListening = false;
      });
    }
  }

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _stopListening();
    } else {
      _isListeningIntentionally = true;
      await _startListening(clearTranscript: false);
    }
  }

  Future<void> _retry() async {
    if (_permissionDenied) {
      await openAppSettings();
      return;
    }
    if (!_speechAvailable) {
      await _initAndListen();
      return;
    }
    _isListeningIntentionally = false;
    await _speech.stop();
    _currentSessionTranscript = '';
    _recordedSegments.clear();
    setState(() {
      _isListening = false;
    });
    await Future.delayed(const Duration(milliseconds: 300));
    _isListeningIntentionally = true;
    await _startListening(clearTranscript: true);
  }

  @override
  void dispose() {
    _isListeningIntentionally = false;
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final appTheme =
        theme.extension<AppThemeExtension>() ?? AppThemeExtension.light;
    final transcript = _transcript.trim();
    final canReview = transcript.isNotEmpty;
    final statusText = _permissionDenied
        ? t.voiceItemPermissionDenied
        : !_speechAvailable
        ? t.voiceItemUnavailable
        : _isListening
        ? t.voiceItemListening
        : t.voiceItemTapToStart;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: appTheme.cardColor,
            borderRadius: AppRadius.cardRadius,
            border: Border.all(color: theme.colorScheme.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap:
                      _isInitializing || _permissionDenied || !_speechAvailable
                      ? null
                      : _toggleListening,
                  borderRadius: AppRadius.cardRadius,
                  child: Padding(
                    padding: const EdgeInsets.all(AppSpacing.xs),
                    child: Row(
                      children: [
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: _isListening
                                ? theme.colorScheme.primaryContainer
                                : theme.colorScheme.surfaceContainerHighest,
                            borderRadius: AppRadius.cardRadius,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.sm),
                            child: Icon(
                              _permissionDenied
                                  ? CupertinoIcons.mic_slash_fill
                                  : CupertinoIcons.mic_fill,
                              color: _isListening
                                  ? theme.colorScheme.onPrimaryContainer
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.md),
                        Expanded(
                          child: Text(
                            statusText,
                            style: AppTypography.subheadlineEmphasized.copyWith(
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  t.voiceItemTranscriptLabel,
                  style: AppTypography.caption1Emphasized.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                if (_recordedSegments.isEmpty && _currentSessionTranscript.isEmpty)
                  Text(
                    t.voiceItemEmptyTranscript,
                    style: AppTypography.headline.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  )
                else ...[
                  if (_recordedSegments.isNotEmpty) ...[
                    Wrap(
                      spacing: AppSpacing.xs,
                      runSpacing: AppSpacing.xs,
                      children: _recordedSegments.map((segment) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.sm,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary.withValues(alpha: 0.12),
                            borderRadius: AppRadius.chipRadius,
                            border: Border.all(
                              color: theme.colorScheme.primary.withValues(alpha: 0.3),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.checkmark_alt,
                                size: 13,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                segment,
                                style: AppTypography.caption1Emphasized.copyWith(
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                  ],
                  if (_currentSessionTranscript.isNotEmpty)
                    Text(
                      '$_currentSessionTranscript...',
                      style: AppTypography.headline.copyWith(
                        fontStyle: FontStyle.italic,
                        color: theme.colorScheme.primary,
                      ),
                    ),
                ],
                const SizedBox(height: AppSpacing.sm),
                Text(
                  t.voiceItemExample(
                    widget.languageCode.toLowerCase().startsWith('id')
                        ? 'tambah dua telur'
                        : 'add two eggs',
                  ),
                  style: AppTypography.footnote.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        FilledButton.icon(
          onPressed: canReview
              ? () => Navigator.of(context).pop(transcript)
              : null,
          icon: const Icon(CupertinoIcons.checkmark_circle),
          label: Text(t.voiceItemReview),
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          onPressed: _isInitializing ? null : _retry,
          icon: Icon(
            _permissionDenied
                ? CupertinoIcons.settings
                : CupertinoIcons.arrow_clockwise,
          ),
          label: Text(t.voiceItemTryAgain),
        ),
      ],
    );
  }
}

String _voiceLocaleId(String languageCode) {
  final normalized = languageCode.trim().replaceAll('-', '_').toLowerCase();
  if (normalized.startsWith('id')) return 'id_ID';
  if (normalized.startsWith('en')) return 'en_US';
  return 'en_US';
}
