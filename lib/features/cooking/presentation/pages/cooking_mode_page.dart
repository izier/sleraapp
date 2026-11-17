import 'dart:async';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/adaptive_dialog.dart';
import '../../../../shared/widgets/inputs/amount_adjuster.dart';
import '../../../../services/ai/ai_providers.dart';
import '../../../../services/ai/cooking_voice_help_service.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../recipe/presentation/widgets/rating_sheet.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';
import '../../domain/services/cooking_voice_guide_service.dart';
import '../../domain/services/cooking_voice_inventory_matcher.dart';
import '../../domain/services/cooking_voice_inventory_planner.dart';
import '../../domain/services/cooking_voice_recipe_text.dart';
import '../providers/group_cook_provider.dart';
import '../widgets/co_chef_header_banner.dart';
import '../providers/cooking_provider.dart';
import '../widgets/deduction_review_sheet.dart';
import '../widgets/step_youtube_embed.dart';
import '../widgets/timer_widget.dart';
import '../widgets/step_video_sync.dart';
import '../widgets/voice_control.dart';
import '../../../../services/audio/sound_service.dart';
import '../widgets/taste_rescue_sheet.dart';
import '../../domain/services/taste_rescue_catalog.dart';
import 'package:wakelock_plus/wakelock_plus.dart';


const double _kCookingSheetMinHeightPx = 72.0;
const double _kCookingSheetDefaultMinFraction = 0.09;
const double _kCookingSheetMaxFraction = 0.65;

bool cookingUsesWideStationForWidth(double width) {
  return SleraBreakpoints.supportsTwoPane(width);
}

/// Computes a collapsed sheet height fraction that keeps the ingredients bar
/// tall enough for its header across compact mobile and web viewports.
double cookingCollapsedSheetFractionForHeight(double availableHeight) {
  if (availableHeight <= 0) {
    return _kCookingSheetDefaultMinFraction;
  }
  return (_kCookingSheetMinHeightPx / availableHeight)
      .clamp(_kCookingSheetDefaultMinFraction, 0.45);
}

class CookingPage extends ConsumerStatefulWidget {
  const CookingPage({super.key, required this.recipe});
  final Recipe recipe;

  @override
  ConsumerState<CookingPage> createState() => _CookingPageState();
}

class _CookingPageState extends ConsumerState<CookingPage>
    with TickerProviderStateMixin {
  late final PageController _pageController;
  final _sheetController = DraggableScrollableController();
  double _collapsedSheetFraction = _kCookingSheetDefaultMinFraction;
  late final AnimationController _alarmController;
  late final AnimationController _videoFlightController;
  late final StateController<bool> _activeStateNotifier;
  late final StateController<bool> _pipVisibleNotifier;
  final _wideIngredientsScrollController = ScrollController();
  ScrollController? _activeScrollController;
  final Map<int, ScrollController> _stepScrollControllers = {};
  final _stepMediaKey = GlobalKey<StepVideoSyncState>();
  final _cookingHostStackKey = GlobalKey();
  final _cookingVideoSlotKey = GlobalKey();
  final ValueNotifier<Rect?> _cookingVideoRectNotifier = ValueNotifier<Rect?>(
    null,
  );
  var _isVideoFullscreen = false;
  var _cookingSyncScheduled = false;
  Rect? _flightFromRect;
  Rect? _lastPaintedRect;
  final _voiceGuide = const CookingVoiceGuideService();
  String? _lastVoiceResponse;

  void _scheduleCookingVideoRectSync() {
    if (_cookingSyncScheduled) return;
    _cookingSyncScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _cookingSyncScheduled = false;
      if (!mounted) return;
      final stackBox =
          _cookingHostStackKey.currentContext?.findRenderObject()
              as RenderBox?;
      final slotBox =
          _cookingVideoSlotKey.currentContext?.findRenderObject()
              as RenderBox?;
      if (stackBox == null ||
          !stackBox.hasSize ||
          slotBox == null ||
          !slotBox.hasSize) {
        return;
      }
      final topLeft = slotBox.localToGlobal(Offset.zero, ancestor: stackBox);
      final nextRect = topLeft & slotBox.size;
      final prev = _cookingVideoRectNotifier.value;
      if (prev != null &&
          (prev.left - nextRect.left).abs() < 0.5 &&
          (prev.top - nextRect.top).abs() < 0.5 &&
          (prev.width - nextRect.width).abs() < 0.5 &&
          (prev.height - nextRect.height).abs() < 0.5) {
        return;
      }
      _cookingVideoRectNotifier.value = nextRect;
    });
  }

  void _toggleVideoFullscreen(bool fullscreen) {
    if (!mounted || _isVideoFullscreen == fullscreen) return;
    setState(() {
      _isVideoFullscreen = fullscreen;
      if (_lastPaintedRect != null) {
        _flightFromRect = _lastPaintedRect;
        _videoFlightController.forward(from: 0.0);
      } else {
        _flightFromRect = null;
        _videoFlightController.value = 1.0;
      }
    });
    if (!fullscreen) {
      _scheduleCookingVideoRectSync();
    }
  }

  ScrollController _getScrollController(int index) {
    return _stepScrollControllers.putIfAbsent(index, () => ScrollController());
  }

  @override
  void initState() {
    super.initState();
    final cookingState = ref.read(cookingProvider);
    final session = cookingState.sessions[widget.recipe.id];
    _pageController = PageController(
      initialPage: session?.currentStepIndex ?? 0,
    );

    _activeStateNotifier = ref.read(isCookingPageActiveProvider.notifier);
    _pipVisibleNotifier = ref.read(cookingPipVisibleProvider.notifier);

    _alarmController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    )..repeat(reverse: true);

    _videoFlightController = AnimationController(
      vsync: this,
      duration: AppAnimations.medium,
      value: 1.0,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ref.read(cookingProvider.notifier).startCooking(widget.recipe);
        _activeStateNotifier.state = true;
        _pipVisibleNotifier.state = true;
        unawaited(WakelockPlus.enable());
      }
    });
  }

  @override
  void dispose() {
    unawaited(WakelockPlus.disable());
    _pageController.dispose();
    _sheetController.dispose();
    _alarmController.dispose();
    _videoFlightController.dispose();
    _cookingVideoRectNotifier.dispose();
    _wideIngredientsScrollController.dispose();
    for (final controller in _stepScrollControllers.values) {
      controller.dispose();
    }
    _stepScrollControllers.clear();
    unawaited(_voiceGuide.stop());

    // Use pre-saved notifiers to update state in dispose
    _activeStateNotifier.state = false;

    super.dispose();
  }

  void _minimizeSheet() {
    if (!mounted) return;
    if (_sheetController.isAttached &&
        _sheetController.size > _collapsedSheetFraction) {
      _sheetController.animateTo(
        _collapsedSheetFraction,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _expandIngredientsSheet() {
    if (!mounted) return;
    if (_sheetController.isAttached) {
      final target = _sheetController.size > (_collapsedSheetFraction + 0.12)
          ? _collapsedSheetFraction
          : _kCookingSheetMaxFraction;
      _sheetController.animateTo(
        target,
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollIngredientsDown() {
    final controller = _activeScrollController;
    if (controller != null && controller.hasClients) {
      final nextOffset = (controller.offset + 150.0).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      controller.animateTo(
        nextOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollIngredientsUp() {
    final controller = _activeScrollController;
    if (controller != null && controller.hasClients) {
      final nextOffset = (controller.offset - 150.0).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      controller.animateTo(
        nextOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollStepDown() {
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    if (session == null) return;
    final controller = _getScrollController(session.currentStepIndex);
    if (controller.hasClients) {
      final nextOffset = (controller.offset + 150.0).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      controller.animateTo(
        nextOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  void _scrollStepUp() {
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    if (session == null) return;
    final controller = _getScrollController(session.currentStepIndex);
    if (controller.hasClients) {
      final nextOffset = (controller.offset - 150.0).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      controller.animateTo(
        nextOffset,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  String? _sharedCookingVideoUrl(Recipe recipe) {
    final direct = recipe.videoUrl?.trim();
    if (direct != null && direct.isNotEmpty) {
      return direct;
    }
    final source = recipe.sourceUrl?.trim();
    if (source != null &&
        source.isNotEmpty &&
        extractYouTubeVideoId(source) != null) {
      return source;
    }
    return null;
  }

  void _nextMedia() {
    _stepMediaKey.currentState?.nextMedia();
  }

  void _previousMedia() {
    _stepMediaKey.currentState?.previousMedia();
  }

  void _playVideo() {
    _stepMediaKey.currentState?.playVideo();
  }

  void _pauseVideo() {
    _stepMediaKey.currentState?.pauseVideo();
  }

  Future<void> _speak(String text) async {
    final settings = ref.read(appSettingsProvider);
    if (!settings.voiceGuideEnabled) return;
    final languageCode = _voiceGuideLanguageCode(settings);
    _lastVoiceResponse = text;
    await _voiceGuide.speak(
      text,
      languageCode: languageCode,
      speechRate: settings.voiceSpeechRate,
    );
  }

  void _speakCurrentStep({bool delayed = false}) {
    void speakNow() {
      if (!mounted) return;
      final session = ref.read(cookingProvider).sessions[widget.recipe.id];
      if (session == null || session.recipe.steps.isEmpty) return;
      final languageCode = _voiceGuideLanguageCode(
        ref.read(appSettingsProvider),
      );
      final phrases = _CookingVoicePhrases(languageCode);
      final voiceRecipe = cookingVoiceRecipeForLanguage(
        session.recipe,
        languageCode,
      );
      final step = voiceRecipe.steps[session.currentStepIndex];
      unawaited(
        _speak(
          phrases.step(
            session.currentStepIndex + 1,
            voiceRecipe.steps.length,
            step.instruction,
          ),
        ),
      );
    }

    if (delayed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => speakNow());
    } else {
      speakNow();
    }
  }

  void _speakIngredients() {
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    if (session == null) return;
    final languageCode = _voiceGuideLanguageCode(ref.read(appSettingsProvider));
    final phrases = _CookingVoicePhrases(languageCode);
    final voiceRecipe = cookingVoiceRecipeForLanguage(
      session.recipe,
      languageCode,
    );
    final ingredients = voiceRecipe.ingredients
        .map(
          (ingredient) =>
              ingredient.localizedDisplayName(true, languageCode: languageCode),
        )
        .where((value) => value.trim().isNotEmpty)
        .take(12)
        .join(', ');
    unawaited(_speak(phrases.ingredients(ingredients)));
  }

  void _speakTimerRemaining() {
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    final languageCode = _voiceGuideLanguageCode(ref.read(appSettingsProvider));
    final phrases = _CookingVoicePhrases(languageCode);
    final timers = session?.timers ?? const <StepTimer>[];
    if (timers.isEmpty) {
      unawaited(_speak(phrases.noTimer));
      return;
    }
    final activeTimer = timers.firstWhere(
      (timer) => timer.isRunning,
      orElse: () => timers.first,
    );
    unawaited(
      _speak(
        phrases.timerRemaining(_spokenDuration(activeTimer.currentRemaining)),
      ),
    );
  }

  bool _currentStepHasTimers() {
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    return session != null && session.timers.isNotEmpty;
  }

  void _goToVoiceStep(CookingVoiceCommand command) {
    final stepNumber = command.stepNumber;
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    if (stepNumber == null || session == null) return;
    final index = stepNumber - 1;
    final languageCode = _voiceGuideLanguageCode(ref.read(appSettingsProvider));
    final phrases = _CookingVoicePhrases(languageCode);
    if (index < 0 || index >= session.recipe.steps.length) {
      unawaited(_speak(phrases.stepUnavailable));
      return;
    }
    ref.read(cookingProvider.notifier).goToStep(widget.recipe.id, index);
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
    _speakCurrentStep(delayed: true);
  }

  void _addVoiceTimerTime(CookingVoiceCommand command) {
    final seconds = command.seconds;
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    final languageCode = _voiceGuideLanguageCode(ref.read(appSettingsProvider));
    final phrases = _CookingVoicePhrases(languageCode);
    if (seconds == null || session == null || session.timers.isEmpty) {
      unawaited(_speak(phrases.noTimer));
      return;
    }
    final timer = session.timers.firstWhere(
      (timer) => timer.isRunning,
      orElse: () => session.timers.first,
    );
    ref
        .read(cookingProvider.notifier)
        .setTimer(widget.recipe.id, timer.id, timer.currentRemaining + seconds);
    unawaited(_speak(phrases.timerAdded(_spokenDuration(seconds))));
  }

  Future<void> _confirmVoiceAction(
    AppSettingsState settings,
    String text,
  ) async {
    if (!settings.voiceConfirmActions) return;
    await _speak(text);
  }

  Future<void> _addVoiceItemToShopping(
    CookingVoiceCommand command,
    AppSettingsState settings,
  ) async {
    final languageCode = _voiceGuideLanguageCode(settings);
    final phrases = _CookingVoicePhrases(languageCode);
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    final plan = session == null
        ? null
        : buildCookingVoiceShoppingPlan(
            rawSubject: command.subject,
            recipe: session.recipe,
            languageCode: languageCode,
          );
    if (plan == null) {
      await _speak(phrases.itemNotFound);
      return;
    }

    try {
      await ref
          .read(shoppingListControllerProvider)
          .addItem(
            name: plan.name,
            quantity: plan.quantity,
            ingredientId: plan.ingredientId,
          );
      await _confirmVoiceAction(
        settings,
        phrases.addedToShopping(plan.confirmationName),
      );
    } catch (_) {
      await _speak(phrases.inventoryFailed);
    }
  }

  Future<void> _markVoiceIngredientUsed(
    CookingVoiceCommand command,
    AppSettingsState settings,
  ) async {
    final languageCode = _voiceGuideLanguageCode(settings);
    final phrases = _CookingVoicePhrases(languageCode);
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    final plan = session == null
        ? null
        : buildCookingVoiceUsedIngredientPlan(
            rawSubject: command.subject,
            recipe: session.recipe,
            languageCode: languageCode,
            checkedIngredientIds: session.checkedIngredients,
          );
    if (session == null || plan == null) {
      await _speak(phrases.itemNotFound);
      return;
    }

    if (!plan.alreadyChecked) {
      ref
          .read(cookingProvider.notifier)
          .toggleIngredient(widget.recipe.id, plan.ingredientId);
    }
    await _confirmVoiceAction(
      settings,
      phrases.markedUsed(plan.ingredientName),
    );
  }

  Future<void> _saveVoiceLeftovers(
    CookingVoiceCommand command,
    AppSettingsState settings,
  ) async {
    final languageCode = _voiceGuideLanguageCode(settings);
    final phrases = _CookingVoicePhrases(languageCode);
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      await _speak(phrases.notAuthenticated);
      return;
    }

    final plan = buildCookingVoiceLeftoverPlan(
      rawSubject: command.subject,
      fallbackRecipeTitle: widget.recipe.title,
    );
    if (plan == null) {
      await _speak(phrases.itemNotFound);
      return;
    }

    try {
      final householdId = await resolvePantryHouseholdId(user);
      final personalization =
          ref.read(personalizationProvider).value ??
          UserPersonalization.empty();
      await ref
          .read(pantryRepositoryProvider)
          .appendSmartParseAdd(
            userId: user.id,
            householdId: householdId,
            actorUserId: user.id,
            draft: plan.draft,
            city: personalization.city,
            district: personalization.district,
            subdistrict: personalization.subdistrict,
          );
      await _confirmVoiceAction(settings, phrases.leftoversSaved(plan.subject));
    } catch (_) {
      await _speak(phrases.inventoryFailed);
    }
  }

  Future<void> _answerCookingVoiceHelp(
    CookingVoiceCommand command,
    AppSettingsState settings,
  ) async {
    final languageCode = _voiceGuideLanguageCode(settings);
    final phrases = _CookingVoicePhrases(languageCode);
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    if (session == null || session.recipe.steps.isEmpty) {
      await _speak(phrases.stepUnavailable);
      return;
    }

    final voiceRecipe = cookingVoiceRecipeForLanguage(
      session.recipe,
      languageCode,
    );
    final currentStep = voiceRecipe.steps[session.currentStepIndex];
    final ingredients = voiceRecipe.ingredients
        .map(
          (ingredient) =>
              ingredient.localizedDisplayName(true, languageCode: languageCode),
        )
        .where((value) => value.trim().isNotEmpty)
        .toList();
    final intent = switch (command.action) {
      VoiceCommandAction.explainStep => CookingVoiceHelpIntent.explainStep,
      VoiceCommandAction.substitutionHelp =>
        CookingVoiceHelpIntent.substitutionHelp,
      VoiceCommandAction.scaleServings => CookingVoiceHelpIntent.scaleServings,
      VoiceCommandAction.reduceSpice => CookingVoiceHelpIntent.reduceSpice,
      _ => null,
    };
    if (intent == null) return;

    await _speak(phrases.aiHelpThinking);
    try {
      final answer = await ref
          .read(cookingVoiceHelpServiceProvider)
          .answer(
            CookingVoiceHelpRequest(
              intent: intent,
              languageCode: languageCode,
              recipeTitle: voiceRecipe.title,
              currentStepNumber: session.currentStepIndex + 1,
              totalSteps: voiceRecipe.steps.length,
              currentStepInstruction: currentStep.instruction,
              ingredients: ingredients,
              servings: voiceRecipe.servings,
              subject: cookingVoiceSubject(command.subject),
            ),
          );
      await _speak(answer);
    } catch (_) {
      await _speak(phrases.aiHelpFailed);
    }
  }

  void _handleVoiceCommand(CookingVoiceCommand command) {
    final settings = ref.read(appSettingsProvider);
    final languageCode = _voiceGuideLanguageCode(settings);
    final phrases = _CookingVoicePhrases(languageCode);
    switch (command.action) {
      case VoiceCommandAction.nextStep:
      case VoiceCommandAction.previousStep:
        if (settings.voiceAutoReadNextStep) {
          _speakCurrentStep(delayed: true);
        }
      case VoiceCommandAction.repeatStep:
      case VoiceCommandAction.readCurrentStep:
        _speakCurrentStep();
      case VoiceCommandAction.readIngredients:
        _speakIngredients();
      case VoiceCommandAction.goToStep:
        _goToVoiceStep(command);
      case VoiceCommandAction.openIngredients:
        if (settings.voiceConfirmActions) {
          unawaited(_speak(phrases.openedIngredients));
        }
      case VoiceCommandAction.closeIngredients:
        if (settings.voiceConfirmActions) {
          unawaited(_speak(phrases.closedIngredients));
        }
      case VoiceCommandAction.startTimer:
        if (settings.voiceTimerAnnouncements) {
          unawaited(
            _speak(
              _currentStepHasTimers() ? phrases.timerStarted : phrases.noTimer,
            ),
          );
        }
      case VoiceCommandAction.pauseTimer:
        if (settings.voiceTimerAnnouncements) {
          unawaited(
            _speak(
              _currentStepHasTimers() ? phrases.timerPaused : phrases.noTimer,
            ),
          );
        }
      case VoiceCommandAction.resumeTimer:
        if (settings.voiceTimerAnnouncements) {
          unawaited(
            _speak(
              _currentStepHasTimers() ? phrases.timerResumed : phrases.noTimer,
            ),
          );
        }
      case VoiceCommandAction.restartTimer:
        if (settings.voiceTimerAnnouncements) {
          unawaited(
            _speak(
              _currentStepHasTimers()
                  ? phrases.timerRestarted
                  : phrases.noTimer,
            ),
          );
        }
      case VoiceCommandAction.stopTimer:
        ref.read(cookingProvider.notifier).pauseAllTimers(widget.recipe.id);
        if (settings.voiceTimerAnnouncements) {
          unawaited(_speak(phrases.timerStopped));
        }
      case VoiceCommandAction.timerRemaining:
        _speakTimerRemaining();
      case VoiceCommandAction.addTimerTime:
        _addVoiceTimerTime(command);
      case VoiceCommandAction.whatHeard:
        unawaited(_speak(phrases.whatHeard(command.words)));
      case VoiceCommandAction.repeatLastResponse:
        final last = _lastVoiceResponse;
        if (last != null && last.trim().isNotEmpty) {
          unawaited(_speak(last));
        } else {
          _speakCurrentStep();
        }
      case VoiceCommandAction.voiceHelp:
        unawaited(_speak(phrases.help));
      case VoiceCommandAction.cancelCommand:
        if (settings.voiceConfirmActions) {
          unawaited(_speak(phrases.cancelled));
        }
      case VoiceCommandAction.undoCommand:
        unawaited(_speak(phrases.undoUnavailable));
      case VoiceCommandAction.explainStep:
      case VoiceCommandAction.substitutionHelp:
      case VoiceCommandAction.scaleServings:
      case VoiceCommandAction.reduceSpice:
        unawaited(_answerCookingVoiceHelp(command, settings));
      case VoiceCommandAction.addToShopping:
        unawaited(_addVoiceItemToShopping(command, settings));
      case VoiceCommandAction.markIngredientUsed:
        unawaited(_markVoiceIngredientUsed(command, settings));
      case VoiceCommandAction.saveLeftovers:
        unawaited(_saveVoiceLeftovers(command, settings));
      case VoiceCommandAction.tasteRescue:
        final detected = TasteRescueCatalog.detectProblemFromVoiceQuery(command.words);
        final session = ref.read(cookingProvider).sessions[widget.recipe.id];
        if (session != null && mounted) {
          TasteRescueSheet.show(
            context,
            recipe: widget.recipe,
            currentStepIndex: session.currentStepIndex,
            initialProblem: detected,
          );
          final spokenFeedback = languageCode.startsWith('id')
              ? 'Membuka pertolongan rasa'
              : 'Opening taste rescue';
          unawaited(_speak(spokenFeedback));
        }
      case VoiceCommandAction.stopListening:
        unawaited(_speak(phrases.stoppedListening));
      case VoiceCommandAction.scrollIngredientsDown:
      case VoiceCommandAction.scrollIngredientsUp:
      case VoiceCommandAction.nextMedia:
      case VoiceCommandAction.previousMedia:
      case VoiceCommandAction.playVideo:
      case VoiceCommandAction.pauseVideo:
      case VoiceCommandAction.scrollStepDown:
      case VoiceCommandAction.scrollStepUp:
        break;
    }
  }

  void _goPreviousStep(String recipeId) {
    ref.read(cookingProvider.notifier).previousStep(recipeId);
    _pageController.previousPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _goNextStep(String recipeId) {
    final session = ref.read(cookingProvider).sessions[recipeId];
    final nextIdx = (session?.currentStepIndex ?? 0) + 1;
    ref.read(soundServiceProvider).playStep(nextIdx + 1);
    ref.read(cookingProvider.notifier).nextStep(recipeId);
    _pageController.nextPage(
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  Future<void> _finishCooking(
    RecipeCookingState session,
    List<dynamic> steps,
  ) async {
    final router = GoRouter.of(context);
    final t = AppLocalizations.of(context)!;
    final recipeId = widget.recipe.id;
    final recipeTitle = widget.recipe.title;

    final reviewResult = await DeductionReviewSheet.show(
      context,
      session.recipe,
      {...session.checkedIngredients, ...session.adjustedQuantities.keys},
      session.adjustedQuantities,
    );

    if (reviewResult == null) return;

    final completion = await ref
        .read(cookingProvider.notifier)
        .finishCooking(
          recipeId,
          adjustments: reviewResult.adjustments,
          depletionStates: reviewResult.depletionStates,
        );

    final completionResult = completion;

    if (completionResult == null) {
      if (mounted) {
        SleraToast.error(context, t.cookingFinishFailed);
      }
      return;
    }

    ref.read(soundServiceProvider).play(
          SleraSound.cookingCompleted,
          haptic: SleraHaptic.heavy,
        );

    if (mounted) {
      final leftoverServings = await _showLeftoverServingsDialog(
        context,
        session.recipe.servings,
      );
      if (leftoverServings != null && leftoverServings > 0) {
        try {
          await ref
              .read(cookingProvider.notifier)
              .recordLeftovers(
                historyId: completionResult.historyId,
                recipeId: recipeId,
                recipeTitle: recipeTitle,
                servings: leftoverServings.toDouble(),
              );
        } catch (_) {
          if (mounted) {
            SleraToast.error(context, t.leftoversSaveFailed);
          }
        }
      }
    }

    if (mounted) {
      router.pop();
      SleraToast.dismiss();

      if (completionResult.depletedIngredientNames.isNotEmpty) {
        final depletedList =
            completionResult.depletedIngredientNames.join(', ');
        SleraToast.info(
          context,
          t.depletionCalibratedToast(depletedList, t.depletionStatusEmpty),
          duration: const Duration(seconds: 4),
          actionLabel: t.shoppingAddItem,
          onAction: () async {
            for (final name in completionResult.depletedIngredientNames) {
              try {
                await ref.read(shoppingListControllerProvider).addItem(
                      name: name,
                      quantity: '1',
                    );
              } catch (_) {}
            }
            final navContext = router.configuration.navigatorKey.currentContext;
            if (navContext != null && navContext.mounted) {
              SleraToast.success(
                navContext,
                t.shoppingItemAdded,
                actionLabel: t.tapToView,
                openRoute: '${RouteNames.kitchen}?tab=shopping',
              );
            }
          },
        );
      } else {
        SleraToast.success(
          context,
          t.cookingFinished,
          actionLabel: completionResult.pantryChanged ? t.undo : t.tapToView,
          onAction: completionResult.pantryChanged
              ? () async {
                  final restored = await ref
                      .read(cookingProvider.notifier)
                      .undoPantryDeductions(completionResult.historyId);
                  if (!restored) return;
                  final navContext =
                      router.configuration.navigatorKey.currentContext;
                  if (navContext != null && navContext.mounted) {
                    SleraToast.info(
                      navContext,
                      t.pantryChangesRestored,
                      actionLabel: t.tapToView,
                      openRoute: '${RouteNames.kitchen}?tab=pantry',
                    );
                  }
                }
              : () => router.go(RouteNames.activity),
        );
      }
      // Show rating sheet after a small delay
      Future.delayed(const Duration(milliseconds: 500), () {
        if (router.configuration.navigatorKey.currentContext != null) {
          RatingSheet.show(
            router.configuration.navigatorKey.currentContext!,
            recipeId,
            recipeTitle,
          );
        }
      });
    }
  }

  Future<void> _showCancelDialog(BuildContext context, WidgetRef ref) async {
    final t = AppLocalizations.of(context)!;
    final confirmed = await AdaptiveDialog.showConfirmation(
      context: context,
      title: t.cancelCooking,
      message: t.cancelCookingProgressLost,
      confirmText: t.confirm,
      cancelText: t.back,
      isDestructive: true,
    );

    if (confirmed == true && context.mounted) {
      ref.read(cookingProvider.notifier).cancelCooking(widget.recipe.id);
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(cookingProvider);
    final session = state.sessions[widget.recipe.id];
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final personalization =
        ref.watch(personalizationProvider).value ?? UserPersonalization.empty();
    final languageCode = Localizations.localeOf(context).languageCode;

    if (session == null) {
      return const Scaffold(body: Center(child: AppleLoadingIndicator()));
    }

    final isAlarmActive = session.alarmActive;
    final steps = session.recipe.steps;
    final sharedVideoUrl = _sharedCookingVideoUrl(session.recipe);
    final activeStep =
        session.currentStepIndex >= 0 &&
            session.currentStepIndex < steps.length
        ? steps[session.currentStepIndex]
        : null;
    if (sharedVideoUrl != null) {
      _scheduleCookingVideoRectSync();
    }

    return PopScope(
      canPop: !_isVideoFullscreen,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _isVideoFullscreen) {
          _toggleVideoFullscreen(false);
          return;
        }
        if (didPop) {
          ref.read(isCookingPageActiveProvider.notifier).state = false;
        }
      },
      child: Stack(
        key: _cookingHostStackKey,
        children: [
          Scaffold(
        appBar: AppBar(
          backgroundColor: isAlarmActive ? theme.colorScheme.error : null,
          leading: Padding(
            padding: const EdgeInsets.only(left: AppSpacing.xs),
            child: SleraIconButton.ghost(
              appIcon: AppIcons.back,
              iconColor: isAlarmActive ? AppColors.textOnPrimary : null,
              onPressed: () => context.pop(),
            ),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                session.recipe.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headline.copyWith(
                  color: isAlarmActive ? AppColors.textOnPrimary : null,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                t.onboardingStepProgress(
                  session.currentStepIndex + 1,
                  steps.length,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption1.copyWith(
                  color: isAlarmActive
                      ? AppColors.textOnPrimary.withValues(alpha: 0.8)
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
          actions: [
            SleraIconButton.ghost(
              icon: session.largeTypeMode
                  ? Icons.text_fields_rounded
                  : Icons.format_size_rounded,
              iconColor: isAlarmActive ? AppColors.textOnPrimary : null,
              tooltip: t.cookingLargeTypeMode,
              onPressed: () => ref
                  .read(cookingProvider.notifier)
                  .toggleLargeTypeMode(widget.recipe.id),
            ),
            const SizedBox(width: AppSpacing.xs),
            SleraIconButton.ghost(
              appIcon: session.handsFreeMode ? AppIcons.mic : AppIcons.micMuted,
              selected: session.handsFreeMode,
              iconColor: isAlarmActive ? AppColors.textOnPrimary : null,
              tooltip: t.cookingHandsFreeMode,
              onPressed: () => ref
                  .read(cookingProvider.notifier)
                  .toggleHandsFreeMode(widget.recipe.id),
            ),
            const SizedBox(width: AppSpacing.xs),
            SleraIconButton.ghost(
              appIcon: AppIcons.tasteRescue,
              selected: true,
              iconColor: isAlarmActive ? AppColors.textOnPrimary : AppColors.star,
              tooltip: t.tasteRescueTooltip,
              onPressed: () => TasteRescueSheet.show(
                context,
                recipe: widget.recipe,
                currentStepIndex: session.currentStepIndex,
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            if (isAlarmActive) ...[
              SleraIconButton.ghost(
                icon: Icons.notifications_off_rounded,
                onPressed: () => ref
                    .read(cookingProvider.notifier)
                    .dismissAlarm(widget.recipe.id),
                iconColor: AppColors.textOnPrimary,
                tooltip: t.dismissAlarm,
              ),
              const SizedBox(width: AppSpacing.xs),
            ],
            Consumer(
              builder: (context, ref, _) {
                final user = ref.watch(authStateProvider).value;
                final householdId = user?.currentHouseholdId;
                if (!isSharedHouseholdId(householdId)) {
                  return const SizedBox.shrink();
                }

                final groupCooksAsync = ref.watch(
                  activeHouseholdGroupCooksProvider(householdId!),
                );

                final hasSession = groupCooksAsync.value?.any(
                  (s) => s.recipeId == widget.recipe.id,
                ) ?? false;

                if (hasSession) return const SizedBox.shrink();

                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: SleraIconButton.ghost(
                    appIcon: AppIcons.people,
                    iconColor: isAlarmActive ? AppColors.textOnPrimary : null,
                    tooltip: t.startGroupCook,
                    onPressed: () async {
                      final id = await ref
                          .read(groupCookControllerProvider)
                          .startSession(
                            recipeId: widget.recipe.id,
                            recipeTitle: widget.recipe.title,
                          );
                      if (id != null && context.mounted) {
                        SleraToast.success(context, t.groupCookStarted);
                      }
                    },
                  ),
                );
              },
            ),
            SleraIconButton.ghost(
              appIcon: AppIcons.close,
              iconColor: isAlarmActive ? AppColors.textOnPrimary : null,
              tooltip: t.cancel,
              onPressed: () => _showCancelDialog(context, ref),
            ),
            const SizedBox(width: AppSpacing.xs),
          ],
        ),
        body: LayoutBuilder(
          builder: (context, constraints) {
            final useWideStation = cookingUsesWideStationForWidth(
              constraints.maxWidth,
            );
            final collapsedSheetFraction =
                cookingCollapsedSheetFractionForHeight(constraints.maxHeight);
            _collapsedSheetFraction = collapsedSheetFraction;
            if (useWideStation) {
              _activeScrollController = _wideIngredientsScrollController;
            }

            final bottomInset = useWideStation
                ? AppSpacing.xl
                : AppSpacing.huge + AppSpacing.xxxl;
            final stepBottomSpacer = useWideStation
                ? AppSpacing.xl
                : AppSpacing.huge * 2;
            final handsFreeSpacer = useWideStation
                ? AppSpacing.xl
                : AppSpacing.huge + AppSpacing.xxxl;
            final stepPadding = EdgeInsets.symmetric(
              horizontal: useWideStation ? AppSpacing.xxl : AppSpacing.xl,
              vertical: AppSpacing.xl,
            );

            final cookingStage = Stack(
              children: [
                GestureDetector(
                  onTap: useWideStation ? null : _minimizeSheet,
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    children: [
                      LinearProgressIndicator(
                        value: (session.currentStepIndex + 1) / steps.length,
                        backgroundColor:
                            theme.colorScheme.surfaceContainerHighest,
                      ),
                      Consumer(
                        builder: (context, ref, _) {
                          final user = ref.watch(authStateProvider).value;
                          final householdId = user?.currentHouseholdId;
                          if (!isSharedHouseholdId(householdId)) {
                            return const SizedBox.shrink();
                          }

                          final groupCooksAsync = ref.watch(
                            activeHouseholdGroupCooksProvider(householdId!),
                          );

                          return groupCooksAsync.when(
                            data: (sessions) {
                              final matching = sessions.where(
                                (s) => s.recipeId == widget.recipe.id,
                              ).toList();
                              if (matching.isEmpty) return const SizedBox.shrink();
                              final activeGroupCook = matching.first;

                              return CoChefHeaderBanner(
                                session: activeGroupCook,
                                currentUserId: user?.id ?? '',
                                onAssignStep: () {
                                  ref
                                      .read(groupCookControllerProvider)
                                      .assignStepToSelf(
                                        activeGroupCook.id,
                                        session.currentStepIndex,
                                      );
                                },
                              );
                            },
                            loading: () => const SizedBox.shrink(),
                            error: (_, _) => const SizedBox.shrink(),

                          );
                        },
                      ),

                      Builder(
                        builder: (context) {
                          if (sharedVideoUrl == null) {
                            return const SizedBox.shrink();
                          }
                          final inlineHeight = StepVideoSync.preferredInlineHeight(
                            context,
                            videoUrl: sharedVideoUrl,
                            fallbackSourceUrl: session.recipe.sourceUrl,
                            compactPortrait: !useWideStation,
                            explicitHeight: useWideStation ? 220 : 195,
                          );
                          return Padding(
                            padding: EdgeInsets.fromLTRB(
                              AppSpacing.md,
                              useWideStation ? AppSpacing.sm : 44,
                              AppSpacing.md,
                              AppSpacing.xs,
                            ),
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxWidth: useWideStation ? 560 : double.infinity,
                              ),
                              child: SizedBox(
                                key: _cookingVideoSlotKey,
                                height: inlineHeight,
                                width: double.infinity,
                              ),
                            ),
                          );
                        },
                      ),

                      Expanded(
                        child: PageView.builder(
                          controller: _pageController,
                          onPageChanged: (index) {
                            // Handle swipe sync
                          },
                          physics: const NeverScrollableScrollPhysics(),
                          itemCount: steps.length,
                          itemBuilder: (context, index) {
                            final step = steps[index];
                            final sharedVideoUrl = _sharedCookingVideoUrl(
                              session.recipe,
                            );
                            final stepSpecificVideos = step.videoUrls
                                .where((u) => u.trim() != sharedVideoUrl)
                                .toList(growable: false);
                            final hasStepMedia =
                                step.imageUrls.isNotEmpty ||
                                stepSpecificVideos.isNotEmpty;
                            final isCurrentStep =
                                index == session.currentStepIndex;
                            final stepBadgeText = t.stepNumberBadge(index + 1);

                            return SingleChildScrollView(
                              controller: _getScrollController(index),
                              padding: stepPadding,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (hasStepMedia) ...[
                                    StepVideoSync(
                                      key: sharedVideoUrl == null && isCurrentStep
                                          ? _stepMediaKey
                                          : null,
                                      imageUrls: step.imageUrls,
                                      videoUrls: stepSpecificVideos,
                                      fallbackSourceUrl:
                                          session.recipe.sourceUrl,
                                      videoTimestamp: step.videoTimestamp,
                                      videoEndTimestamp: step.videoEndTimestamp,
                                      enforceClipEnd: false,
                                      compactPortrait: !useWideStation,
                                    ),
                                    const SizedBox(height: AppSpacing.md),
                                  ],
                                  Text(
                                    stepBadgeText.toUpperCase(),
                                    style: theme.textTheme.labelLarge?.copyWith(
                                      color: theme.colorScheme.primary,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 2.0,
                                    ),
                                  ),
                                  const SizedBox(height: AppSpacing.md),
                                  ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: useWideStation
                                          ? 760
                                          : double.infinity,
                                    ),
                                    child: Text(
                                      step.instruction,
                                      textAlign: TextAlign.center,
                                      style:
                                          (session.largeTypeMode
                                                  ? theme.textTheme.displaySmall
                                                  : theme
                                                        .textTheme
                                                        .headlineSmall)
                                              ?.copyWith(
                                                height: session.largeTypeMode
                                                    ? 1.35
                                                    : 1.5,
                                                fontWeight:
                                                    session.largeTypeMode
                                                    ? FontWeight.w700
                                                    : null,
                                              ),
                                    ),
                                  ),
                                  SizedBox(height: stepBottomSpacer),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      if (session.timers.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.md),
                        CookingTimer(recipeId: widget.recipe.id),
                      ],
                      if (session.handsFreeMode) ...[
                        SizedBox(height: handsFreeSpacer),
                      ] else ...[
                        const SizedBox(height: AppSpacing.xl),
                        Padding(
                          padding: EdgeInsets.fromLTRB(
                            AppSpacing.xl,
                            0,
                            AppSpacing.xl,
                            bottomInset,
                          ),
                          child: Row(
                            children: [
                              if (session.currentStepIndex > 0)
                                Expanded(
                                  child: SleraButton.outlined(
                                    size: SleraButtonSize.large,
                                    width: double.infinity,
                                    foregroundColor: isAlarmActive
                                        ? theme.colorScheme.error
                                        : null,
                                    label: t.back,
                                    onPressed: () {
                                      _goPreviousStep(widget.recipe.id);
                                    },
                                  ),
                                ),
                              if (session.currentStepIndex > 0)
                                const SizedBox(width: AppSpacing.md),
                              Expanded(
                                flex: 2,
                                child: SleraButton.filled(
                                  size: SleraButtonSize.large,
                                  width: double.infinity,
                                  backgroundColor: isAlarmActive
                                      ? theme.colorScheme.error
                                      : null,
                                  foregroundColor: isAlarmActive
                                      ? AppColors.textOnPrimary
                                      : null,
                                  label:
                                      session.currentStepIndex <
                                          steps.length - 1
                                      ? t.nextStep
                                      : t.finish,
                                  onPressed:
                                      session.currentStepIndex <
                                          steps.length - 1
                                      ? () => _goNextStep(widget.recipe.id)
                                      : () => _finishCooking(session, steps),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (session.handsFreeMode)
                  VoiceControl(
                    onNextStep: () => _goNextStep(widget.recipe.id),
                    onPreviousStep: () => _goPreviousStep(widget.recipe.id),
                    onOpenIngredients: _expandIngredientsSheet,
                    onCloseIngredients: _minimizeSheet,
                    onScrollIngredientsDown: _scrollIngredientsDown,
                    onScrollIngredientsUp: _scrollIngredientsUp,
                    onStartTimer: () {
                      final state = ref.read(cookingProvider);
                      final session = state.sessions[widget.recipe.id];
                      if (session == null || session.timers.isEmpty) return;
                      final firstInactive = session.timers.firstWhere(
                        (t) => !t.isRunning && t.currentRemaining > 0,
                        orElse: () => session.timers.firstWhere(
                          (t) => !t.isRunning,
                          orElse: () => session.timers.first,
                        ),
                      );
                      ref
                          .read(cookingProvider.notifier)
                          .toggleTimer(widget.recipe.id, firstInactive.id);
                    },
                    onPauseTimer: () {
                      ref
                          .read(cookingProvider.notifier)
                          .pauseAllTimers(widget.recipe.id);
                    },
                    onResumeTimer: () {
                      final state = ref.read(cookingProvider);
                      final session = state.sessions[widget.recipe.id];
                      if (session == null || session.timers.isEmpty) return;
                      final firstInactive = session.timers.firstWhere(
                        (t) => !t.isRunning && t.currentRemaining > 0,
                        orElse: () => session.timers.firstWhere(
                          (t) => !t.isRunning,
                          orElse: () => session.timers.first,
                        ),
                      );
                      ref
                          .read(cookingProvider.notifier)
                          .toggleTimer(widget.recipe.id, firstInactive.id);
                    },
                    onRestartTimer: () {
                      ref
                          .read(cookingProvider.notifier)
                          .restartTimers(widget.recipe.id);
                    },
                    onScrollStepDown: _scrollStepDown,
                    onScrollStepUp: _scrollStepUp,
                    onNextMedia: _nextMedia,
                    onPreviousMedia: _previousMedia,
                    onPlayVideo: _playVideo,
                    onPauseVideo: _pauseVideo,
                    onCommand: _handleVoiceCommand,
                    languageCode: languageCode,
                  ),
                if (isAlarmActive)
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _alarmController,
                      builder: (context, child) => Container(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: theme.colorScheme.error.withValues(
                              alpha: _alarmController.value,
                            ),
                            width: 8,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (!useWideStation)
                  Positioned(
                    top: AppSpacing.sm,
                    right: AppSpacing.md,
                    child: Material(
                      color: AppColors.transparent,
                      child: InkWell(
                        onTap: _expandIngredientsSheet,
                        borderRadius: BorderRadius.circular(AppRadius.full),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(AppRadius.full),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant
                                  .withValues(alpha: 0.4),
                            ),
                            boxShadow: AppShadows.card,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              AppIcon(
                                AppIcons.list,
                                size: 13,
                                color: theme.colorScheme.primary,
                              ),
                              const SizedBox(width: AppSpacing.xs),
                              Text(
                                '${t.ingredients} (${session.recipe.ingredients.length})',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                if (!useWideStation)
                  DraggableScrollableSheet(
                    controller: _sheetController,
                    initialChildSize: collapsedSheetFraction,
                    minChildSize: collapsedSheetFraction,
                    maxChildSize: _kCookingSheetMaxFraction,
                    snap: true,
                    snapSizes: [
                      collapsedSheetFraction,
                      _kCookingSheetMaxFraction,
                    ],
                    builder: (context, scrollController) {
                      _activeScrollController = scrollController;
                      return CookingIngredientsSheet(
                        recipeId: widget.recipe.id,
                        session: session,
                        personalization: personalization,
                        languageCode: languageCode,
                        scrollController: scrollController,
                        sheetController: _sheetController,
                        minChildSize: collapsedSheetFraction,
                        maxChildSize: _kCookingSheetMaxFraction,
                        onClose: _minimizeSheet,
                      );
                    },
                  ),
              ],
            );

            if (!useWideStation) {
              return cookingStage;
            }

            final panelWidth = constraints.maxWidth >= 1100 ? 380.0 : 320.0;
            return Row(
              children: [
                Expanded(child: cookingStage),
                VerticalDivider(
                  width: 1,
                  color: theme.dividerColor.withValues(alpha: 0.45),
                ),
                SizedBox(
                  width: panelWidth,
                  child: _CookingIngredientsPanel(
                    recipeId: widget.recipe.id,
                    session: session,
                    personalization: personalization,
                    languageCode: languageCode,
                    scrollController: _wideIngredientsScrollController,
                  ),
                ),
              ],
            );
          },
        ),
      ),
      if (sharedVideoUrl != null)
        ValueListenableBuilder<Rect?>(
          valueListenable: _cookingVideoRectNotifier,
          builder: (context, slotRect, _) {
            final screenSize = MediaQuery.sizeOf(context);
            final useWideStation = cookingUsesWideStationForWidth(
              screenSize.width,
            );
            final inlineHeight = useWideStation ? 220.0 : 195.0;

            return AnimatedBuilder(
              animation: _videoFlightController,
              builder: (context, _) {
                final targetVisible = _isVideoFullscreen || slotRect != null;
                final targetRect = _isVideoFullscreen
                    ? Rect.fromLTWH(0, 0, screenSize.width, screenSize.height)
                    : (slotRect ??
                          Rect.fromLTWH(
                            0,
                            -inlineHeight - AppSpacing.xxl,
                            screenSize.width,
                            inlineHeight,
                          ));
                final flightT = Curves.easeOutCubic.transform(
                  _videoFlightController.value,
                );
                final isFlying =
                    flightT < 1.0 && _flightFromRect != null && targetVisible;
                final paintRect = isFlying
                    ? Rect.lerp(_flightFromRect!, targetRect, flightT)!
                    : targetRect;

                final wasFullscreenFlight =
                    isFlying &&
                    !_isVideoFullscreen &&
                    _flightFromRect != null &&
                    (_flightFromRect!.width - screenSize.width).abs() < 2.0 &&
                    (_flightFromRect!.height - screenSize.height).abs() < 2.0;
                final backdropOpacity = _isVideoFullscreen
                    ? (isFlying ? flightT : 1.0)
                    : (wasFullscreenFlight ? (1.0 - flightT) : 0.0);

                if (targetVisible) {
                  _lastPaintedRect = paintRect;
                }

                return Stack(
                  children: [
                    if (backdropOpacity > 0.0)
                      Positioned.fill(
                        child: IgnorePointer(
                          ignoring: !_isVideoFullscreen,
                          child: Opacity(
                            opacity: backdropOpacity.clamp(0.0, 1.0),
                            child: const ColoredBox(color: AppColors.bgDark),
                          ),
                        ),
                      ),
                    Positioned(
                      left: paintRect.left,
                      top: paintRect.top,
                      width: paintRect.width,
                      height: paintRect.height,
                      child: Offstage(
                        offstage: !targetVisible,
                        child: StepVideoSync(
                          key: _stepMediaKey,
                          imageUrls: const [],
                          videoUrls: const [],
                          fallbackVideoUrl: sharedVideoUrl,
                          fallbackSourceUrl: session.recipe.sourceUrl,
                          videoTimestamp: activeStep?.videoTimestamp,
                          enforceClipEnd: false,
                          autoActivateEmbed: true,
                          compactPortrait:
                              !_isVideoFullscreen && !useWideStation,
                          fullscreenMode: _isVideoFullscreen,
                          onFullscreenRequested: () =>
                              _toggleVideoFullscreen(true),
                          onExitFullscreen: () =>
                              _toggleVideoFullscreen(false),
                          height: paintRect.height,
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
        ],
      ),
    );
  }
}

@visibleForTesting
class CookingIngredientsSheet extends StatelessWidget {
  const CookingIngredientsSheet({
    super.key,
    required this.recipeId,
    required this.session,
    required this.personalization,
    required this.languageCode,
    required this.scrollController,
    required this.sheetController,
    required this.onClose,
    this.minChildSize = _kCookingSheetDefaultMinFraction,
    this.maxChildSize = _kCookingSheetMaxFraction,
  });

  final String recipeId;
  final RecipeCookingState session;
  final UserPersonalization personalization;
  final String languageCode;
  final ScrollController scrollController;
  final DraggableScrollableController sheetController;
  final VoidCallback onClose;
  final double minChildSize;
  final double maxChildSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final scaledTitleHeight = MediaQuery.textScalerOf(context).scale(32.0);
    final minExpandedLayoutHeight = 32.0 + math.max(36.0, scaledTitleHeight);

    final header = GestureDetector(
      onVerticalDragUpdate: (details) {
        final delta = details.primaryDelta ?? 0;
        final currentSize = sheetController.size;
        final viewportHeight = MediaQuery.sizeOf(context).height;
        if (viewportHeight <= 0) return;
        final newSize = (currentSize - delta / viewportHeight).clamp(
          minChildSize,
          maxChildSize,
        );
        sheetController.jumpTo(newSize);
      },
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurfaceVariant.withValues(
                  alpha: 0.4,
                ),
                borderRadius: BorderRadius.circular(AppRadius.xs),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    t.ingredients,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                SleraIconButton.ghost(
                  appIcon: AppIcons.chevronDown,
                  size: SleraIconButtonSize.small,
                  onPressed: onClose,
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
      ),
    );

    return Container(
      decoration: const BoxDecoration(
        boxShadow: AppShadows.modal,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
      ),
      child: Material(
        color: theme.colorScheme.surface,
        borderRadius: const BorderRadius.vertical(
          top: Radius.circular(AppRadius.xxl),
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxHeight < minExpandedLayoutHeight) {
              return SingleChildScrollView(
                controller: scrollController,
                physics: const ClampingScrollPhysics(),
                child: header,
              );
            }

            return Column(
              children: [
                header,
                Expanded(
                  child: _CookingIngredientsList(
                    recipeId: recipeId,
                    session: session,
                    personalization: personalization,
                    languageCode: languageCode,
                    scrollController: scrollController,
                    horizontalPadding: AppSpacing.xl,
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _CookingIngredientsPanel extends StatelessWidget {
  const _CookingIngredientsPanel({
    required this.recipeId,
    required this.session,
    required this.personalization,
    required this.languageCode,
    required this.scrollController,
  });

  final String recipeId;
  final RecipeCookingState session;
  final UserPersonalization personalization;
  final String languageCode;
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return ColoredBox(
      color: theme.colorScheme.surface,
      child: SafeArea(
        top: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.lg,
                AppSpacing.sm,
              ),
              child: Text(
                t.ingredients,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Expanded(
              child: _CookingIngredientsList(
                recipeId: recipeId,
                session: session,
                personalization: personalization,
                languageCode: languageCode,
                scrollController: scrollController,
                horizontalPadding: AppSpacing.lg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CookingIngredientsList extends ConsumerWidget {
  const _CookingIngredientsList({
    required this.recipeId,
    required this.session,
    required this.personalization,
    required this.languageCode,
    required this.scrollController,
    required this.horizontalPadding,
  });

  final String recipeId;
  final RecipeCookingState session;
  final UserPersonalization personalization;
  final String languageCode;
  final ScrollController scrollController;
  final double horizontalPadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final ingredients = session.recipe.ingredients;

    return ListView.builder(
      controller: scrollController,
      physics: const ClampingScrollPhysics(),
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
      itemCount: ingredients.length + 1,
      itemBuilder: (context, index) {
        if (index == ingredients.length) {
          return const SizedBox(height: AppSpacing.xl);
        }

        final ingredient = ingredients[index];
        final isChecked = session.checkedIngredients.contains(ingredient.id);
        final adjustedQty =
            session.adjustedQuantities[ingredient.id] ?? ingredient.quantity;

        return CheckboxListTile(
          value: isChecked,
          onChanged: (_) {
            ref
                .read(cookingProvider.notifier)
                .toggleIngredient(recipeId, ingredient.id);
          },
          title: Text(
            ingredient.localizedDisplayName(
              personalization.isMetric,
              region: personalization.region,
              languageCode: languageCode,
              style: personalization.quantityDisplayStyle,
            ),
            style: AppTypography.body.copyWith(
              decoration: isChecked ? TextDecoration.lineThrough : null,
              color: isChecked ? theme.colorScheme.onSurfaceVariant : null,
            ),
          ),
          subtitle: isChecked
              ? Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: AppSpacing.sm,
                    runSpacing: AppSpacing.xs,
                    children: [
                      Text(
                        '${t.cookingDeductionUsed}:',
                        style: theme.textTheme.bodySmall,
                      ),
                      AmountAdjuster(
                        value: adjustedQty,
                        unit: ingredient.unit,
                        compact: true,
                        onChanged: (val) => ref
                            .read(cookingProvider.notifier)
                            .adjustQuantity(recipeId, ingredient.id, val),
                      ),
                    ],
                  ),
                )
              : null,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
        );
      },
    );
  }
}

String _voiceGuideLanguageCode(AppSettingsState settings) {
  final code = settings.voiceLanguageCode;
  if (code.isNotEmpty && code != 'app') return code;
  return settings.locale.languageCode;
}

String _spokenDuration(int seconds) {
  final safeSeconds = seconds < 0 ? 0 : seconds;
  final minutes = safeSeconds ~/ 60;
  final remainingSeconds = safeSeconds % 60;
  if (minutes > 0 && remainingSeconds > 0) {
    return '$minutes min $remainingSeconds sec';
  }
  if (minutes > 0) return '$minutes min';
  return '$remainingSeconds sec';
}

class _CookingVoicePhrases {
  const _CookingVoicePhrases(this.languageCode);

  final String languageCode;

  bool get _id => languageCode.toLowerCase().startsWith('id');

  String step(int current, int total, String instruction) => _id
      ? 'Langkah $current dari $total. $instruction'
      : 'Step $current of $total. $instruction';

  String ingredients(String ingredients) {
    if (ingredients.trim().isEmpty) {
      return _id ? 'Belum ada bahan untuk resep ini.' : 'No ingredients found.';
    }
    return _id ? 'Bahan: $ingredients.' : 'Ingredients: $ingredients.';
  }

  String timerRemaining(String time) =>
      _id ? 'Sisa timer $time.' : 'Timer remaining: $time.';

  String timerAdded(String time) =>
      _id ? 'Ditambahkan $time ke timer.' : 'Added $time to the timer.';

  String whatHeard(String words) =>
      _id ? 'Aku mendengar: $words.' : 'I heard: $words.';

  String addedToShopping(String item) =>
      _id ? '$item ditambahkan ke daftar belanja.' : 'Added $item to shopping.';

  String markedUsed(String item) =>
      _id ? '$item ditandai sudah dipakai.' : 'Marked $item as used.';

  String leftoversSaved(String item) =>
      _id ? 'Sisa $item disimpan ke stok.' : 'Saved leftover $item to pantry.';

  String get noTimer =>
      _id ? 'Tidak ada timer di langkah ini.' : 'No timer on this step.';

  String get itemNotFound => _id
      ? 'Aku belum yakin bahan mana yang dimaksud.'
      : 'I am not sure which item you mean.';

  String get notAuthenticated => _id
      ? 'Masuk dulu untuk mengubah stok atau belanja.'
      : 'Sign in first to change pantry or shopping.';

  String get inventoryFailed => _id
      ? 'Maaf, perubahan stok atau belanja belum berhasil.'
      : 'Sorry, I could not update pantry or shopping.';

  String get timerStarted => _id ? 'Timer dimulai.' : 'Timer started.';

  String get timerPaused => _id ? 'Timer dijeda.' : 'Timer paused.';

  String get timerResumed => _id ? 'Timer dilanjutkan.' : 'Timer resumed.';

  String get timerRestarted => _id ? 'Timer diulang.' : 'Timer restarted.';

  String get timerStopped => _id ? 'Timer dihentikan.' : 'Timer stopped.';

  String get stepUnavailable => _id
      ? 'Langkah itu tidak ada di resep ini.'
      : 'That step is not in this recipe.';

  String get openedIngredients =>
      _id ? 'Daftar bahan dibuka.' : 'Ingredient list opened.';

  String get closedIngredients =>
      _id ? 'Daftar bahan ditutup.' : 'Ingredient list closed.';

  String get help => _id
      ? 'Kamu bisa bilang: lanjut, kembali, bacakan langkah, bacakan bahan, sisa waktu, tambah lima menit, atau berhenti mendengarkan.'
      : 'You can say: next step, go back, read the step, read ingredients, time left, add five minutes, or stop listening.';

  String get cancelled => _id ? 'Perintah dibatalkan.' : 'Command cancelled.';

  String get undoUnavailable => _id
      ? 'Belum ada tindakan suara yang bisa diurungkan.'
      : 'There is no voice action to undo yet.';

  String get aiHelpThinking => _id
      ? 'Sebentar, aku cek langkah ini.'
      : 'One moment, checking this step.';

  String get aiHelpFailed => _id
      ? 'Maaf, bantuan masak belum berhasil disiapkan.'
      : 'Sorry, I could not prepare cooking help right now.';

  String get inventoryUnsupported => _id
      ? 'Aksi stok dan belanja dari mode suara belum siap.'
      : 'Pantry and shopping voice actions are not ready yet.';

  String get stoppedListening =>
      _id ? 'Baik, aku berhenti mendengarkan.' : 'Okay, I stopped listening.';
}

Future<int?> _showLeftoverServingsDialog(
  BuildContext context,
  int defaultServings,
) {
  return showDialog<int>(
    context: context,
    builder: (context) => _LeftoverServingsDialog(
      initialServings: defaultServings > 1 ? 1 : defaultServings,
    ),
  );
}

class _LeftoverServingsDialog extends StatefulWidget {
  const _LeftoverServingsDialog({required this.initialServings});

  final int initialServings;

  @override
  State<_LeftoverServingsDialog> createState() =>
      _LeftoverServingsDialogState();
}

class _LeftoverServingsDialogState extends State<_LeftoverServingsDialog> {
  late int _servings;

  @override
  void initState() {
    super.initState();
    _servings = widget.initialServings.clamp(1, 12).toInt();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return AdaptiveDialog(
      title: t.leftoversSaveTitle,
      contentWidget: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(t.leftoversSaveMessage, style: theme.textTheme.bodyMedium),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: [
              Expanded(child: Text(t.servings)),
              SleraIconButton.ghost(
                size: SleraIconButtonSize.small,
                appIcon: AppIcons.removeCircle,
                onPressed: _servings > 1
                    ? () => setState(() => _servings--)
                    : null,
              ),
              Text(
                '$_servings',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              SleraIconButton.ghost(
                size: SleraIconButtonSize.small,
                appIcon: AppIcons.addCircle,
                onPressed: _servings < 12
                    ? () => setState(() => _servings++)
                    : null,
              ),
            ],
          ),
        ],
      ),
      actions: [
        AdaptiveDialogAction(
          onPressed: () => Navigator.of(context).pop(0),
          child: Text(t.leftoversNone),
        ),
        AdaptiveDialogAction(
          onPressed: () => Navigator.of(context).pop(null),
          child: Text(t.cancel),
        ),
        AdaptiveDialogAction(
          isDefault: true,
          onPressed: () => Navigator.of(context).pop(_servings),
          child: Text(t.save),
        ),
      ],
    );
  }
}
