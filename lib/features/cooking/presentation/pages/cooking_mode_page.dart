import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:material_ui/material_ui.dart' hide Step;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:go_router/go_router.dart';

import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme.dart';
import '../../../../core/monetization/ai_credit_policy.dart';
import '../../../../core/monetization/ai_credit_service.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/ds/slera_page_header.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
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
import '../../../plates/presentation/widgets/share_plate_sheet.dart';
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
const double _kCookingSheetMaxFraction = 0.85;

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
  late final StateController<bool> _activeStateNotifier;
  late final StateController<bool> _pipVisibleNotifier;
  final _wideIngredientsScrollController = ScrollController();
  ScrollController? _activeScrollController;
  final Map<int, ScrollController> _stepScrollControllers = {};
  final _stepMediaKey = GlobalKey<StepVideoSyncState>();
  final _cookingHostStackKey = GlobalKey();
  final _cookingScrollViewportKey = GlobalKey();
  final _cookingVideoSlotKey = GlobalKey();
  final _cookingStageScrollController = ScrollController();
  final ValueNotifier<({Rect slotRect, double viewportTop})?>
  _cookingVideoGeometryNotifier =
      ValueNotifier<({Rect slotRect, double viewportTop})?>(null);
  final ValueNotifier<double> _sheetExtentNotifier = ValueNotifier<double>(
    _kCookingSheetDefaultMinFraction,
  );
  var _isCookingVideoExpanded = false;
  var _cookingSyncScheduled = false;
  var _isFinishing = false;
  final _voiceGuide = const CookingVoiceGuideService();
  String? _lastVoiceResponse;

  void _handleSheetExtentChanged() {
    if (!mounted || !_sheetController.isAttached) return;
    final next = _sheetController.size;
    if ((_sheetExtentNotifier.value - next).abs() > 0.002) {
      _sheetExtentNotifier.value = next;
    }
  }

  void _toggleCookingVideoSize() {
    if (!mounted) return;
    setState(() => _isCookingVideoExpanded = !_isCookingVideoExpanded);
    _scheduleCookingVideoRectSync();
  }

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
      final viewportBox =
          _cookingScrollViewportKey.currentContext?.findRenderObject()
              as RenderBox?;
      final viewportTop =
          (viewportBox != null && viewportBox.hasSize)
          ? viewportBox.localToGlobal(Offset.zero, ancestor: stackBox).dy
          : 0.0;
      final topLeft = slotBox.localToGlobal(Offset.zero, ancestor: stackBox);
      final nextRect = topLeft & slotBox.size;
      final prev = _cookingVideoGeometryNotifier.value;
      if (prev != null &&
          (prev.viewportTop - viewportTop).abs() < 0.5 &&
          (prev.slotRect.left - nextRect.left).abs() < 0.5 &&
          (prev.slotRect.top - nextRect.top).abs() < 0.5 &&
          (prev.slotRect.width - nextRect.width).abs() < 0.5 &&
          (prev.slotRect.height - nextRect.height).abs() < 0.5) {
        return;
      }
      _cookingVideoGeometryNotifier.value = (
        slotRect: nextRect,
        viewportTop: viewportTop,
      );
    });
  }

  void _toggleIngredientsSheet() {
    if (!mounted || !_sheetController.isAttached) return;
    final isExpanded =
        _sheetController.size > (_collapsedSheetFraction + 0.08);
    _sheetController.animateTo(
      isExpanded ? _collapsedSheetFraction : _kCookingSheetMaxFraction,
      duration: AppAnimations.medium,
      curve: AppAnimations.decelerate,
    );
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
      duration: AppAnimations.slow,
    )..repeat(reverse: true);
    _sheetController.addListener(_handleSheetExtentChanged);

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
    _sheetController.removeListener(_handleSheetExtentChanged);
    _sheetController.dispose();
    _cookingStageScrollController.dispose();
    _alarmController.dispose();
    _cookingVideoGeometryNotifier.dispose();
    _sheetExtentNotifier.dispose();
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
        duration: AppAnimations.medium,
        curve: AppAnimations.decelerate,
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
        duration: AppAnimations.medium,
        curve: AppAnimations.decelerate,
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
        duration: AppAnimations.medium,
        curve: AppAnimations.decelerate,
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
        duration: AppAnimations.medium,
        curve: AppAnimations.decelerate,
      );
    }
  }

  void _scrollStepDown() {
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    if (session == null) return;
    final perStep = _getScrollController(session.currentStepIndex);
    final controller = perStep.hasClients
        ? perStep
        : _cookingStageScrollController;
    if (controller.hasClients) {
      final nextOffset = (controller.offset + 150.0).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      controller.animateTo(
        nextOffset,
        duration: AppAnimations.medium,
        curve: AppAnimations.decelerate,
      );
    }
  }

  void _scrollStepUp() {
    final session = ref.read(cookingProvider).sessions[widget.recipe.id];
    if (session == null) return;
    final perStep = _getScrollController(session.currentStepIndex);
    final controller = perStep.hasClients
        ? perStep
        : _cookingStageScrollController;
    if (controller.hasClients) {
      final nextOffset = (controller.offset - 150.0).clamp(
        0.0,
        controller.position.maxScrollExtent,
      );
      controller.animateTo(
        nextOffset,
        duration: AppAnimations.medium,
        curve: AppAnimations.decelerate,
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
    if (_pageController.hasClients) {
      _pageController.animateToPage(
        index,
        duration: AppAnimations.medium,
        curve: AppAnimations.standard,
      );
    }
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

    final user = ref.read(authStateProvider).value;
    if (user == null) {
      await _speak(phrases.aiHelpSignIn);
      return;
    }

    final creditResult = await ref.read(aiCreditServiceProvider).spend(
          user: user,
          action: AiCreditAction.cookingVoiceHelp,
          sourceId: widget.recipe.id,
        );
    if (!creditResult.allowed) {
      final spokenError = switch (creditResult.reason) {
        AiCreditDenialReason.insufficientCredits =>
          phrases.aiHelpInsufficientCredits,
        AiCreditDenialReason.dailyGuardrail => phrases.aiHelpDailyGuardrail,
        AiCreditDenialReason.unauthenticated => phrases.aiHelpSignIn,
        _ => phrases.aiHelpFailed,
      };
      await _speak(spokenError);
      return;
    }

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
      await ref.read(aiCreditServiceProvider).refund(creditResult.spend);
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

  Widget _buildStepInstructionContent({
    required ThemeData theme,
    required AppThemeExtension ext,
    required AppLocalizations t,
    required RecipeCookingState session,
    required int stepIndex,
    required dynamic step,
    required bool useWideStation,
  }) {
    final stepBadgeText = t.stepNumberBadge(stepIndex + 1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          stepBadgeText.toUpperCase(),
          style: AppTypography.labelLarge.copyWith(
            color: ext.primaryText,
            fontWeight: FontWeight.w800,
            letterSpacing: 2.0,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: useWideStation ? 760 : 640,
          ),
          child: Text(
            step.instruction,
            textAlign: TextAlign.center,
            style:
                (session.largeTypeMode
                        ? theme.textTheme.displaySmall
                        : theme.textTheme.headlineSmall)
                    ?.copyWith(
                      color: ext.textPrimary,
                      height: session.largeTypeMode ? 1.35 : 1.5,
                      fontWeight: session.largeTypeMode
                          ? FontWeight.w700
                          : null,
                    ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepNavigationRow({
    required AppThemeExtension ext,
    required AppLocalizations t,
    required RecipeCookingState session,
    required List<dynamic> steps,
    required bool isAlarmActive,
    required bool useWideStation,
    required EdgeInsetsGeometry padding,
  }) {
    return Padding(
      padding: padding,
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: useWideStation ? 640 : 560),
          child: Row(
            children: [
              if (session.currentStepIndex > 0)
                Expanded(
                  flex: 2,
                  child: SleraButton.outlined(
                    size: SleraButtonSize.large,
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.md,
                    ),
                    foregroundColor: isAlarmActive ? ext.errorText : null,
                    onPressed: () => _goPreviousStep(widget.recipe.id),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        t.back,
                        softWrap: false,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              if (session.currentStepIndex > 0)
                const SizedBox(width: AppSpacing.md),
              Expanded(
                flex: 3,
                child: SleraButton.filled(
                  size: SleraButtonSize.large,
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.md,
                  ),
                  backgroundColor: isAlarmActive ? AppColors.error : null,
                  foregroundColor: isAlarmActive
                      ? AppColors.textOnPrimary
                      : null,
                  isLoading: _isFinishing,
                  onPressed: _isFinishing
                      ? null
                      : (session.currentStepIndex < steps.length - 1
                            ? () => _goNextStep(widget.recipe.id)
                            : () => _finishCooking(session, steps)),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      session.currentStepIndex < steps.length - 1
                          ? t.nextStep
                          : t.finish,
                      softWrap: false,
                      maxLines: 1,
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

  void _goPreviousStep(String recipeId) {
    ref.read(cookingProvider.notifier).previousStep(recipeId);
    if (_pageController.hasClients) {
      _pageController.previousPage(
        duration: AppAnimations.medium,
        curve: AppAnimations.standard,
      );
    }
  }

  void _goNextStep(String recipeId) {
    final session = ref.read(cookingProvider).sessions[recipeId];
    final nextIdx = (session?.currentStepIndex ?? 0) + 1;
    ref.read(soundServiceProvider).playStep(nextIdx + 1);
    ref.read(cookingProvider.notifier).nextStep(recipeId);
    if (_pageController.hasClients) {
      _pageController.nextPage(
        duration: AppAnimations.medium,
        curve: AppAnimations.standard,
      );
    }
  }

  Future<void> _finishCooking(
    RecipeCookingState session,
    List<dynamic> steps,
  ) async {
    if (_isFinishing) return;
    setState(() => _isFinishing = true);

    try {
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
        final cookingNotifier = ref.read(cookingProvider.notifier);
        final shoppingController = ref.read(shoppingListControllerProvider);
        final currentUser = ref.read(authStateProvider).asData?.value;
        final isSignedIn = currentUser != null;
        if (router.canPop()) {
          router.pop();
        } else {
          router.go(RouteNames.home);
        }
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
              try {
                await shoppingController.addItems([
                  for (final name in completionResult.depletedIngredientNames)
                    (
                      name: name,
                      quantity: '1',
                      category: null,
                      storageType: null,
                      price: null,
                      currency: null,
                      ingredientId: null,
                      needsMapping: null,
                    ),
                ]);
                final navContext =
                    router.configuration.navigatorKey.currentContext;
                if (navContext != null && navContext.mounted) {
                  SleraToast.success(
                    navContext,
                    t.shoppingItemAdded,
                    actionLabel: t.tapToView,
                    openRoute: '${RouteNames.kitchen}?tab=shopping',
                  );
                }
              } catch (_) {
                final navContext =
                    router.configuration.navigatorKey.currentContext;
                if (navContext != null && navContext.mounted) {
                  SleraToast.error(navContext, t.errorSomethingWentWrong);
                }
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
                    try {
                      final restored = await cookingNotifier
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
                    } catch (_) {
                      final navContext =
                          router.configuration.navigatorKey.currentContext;
                      if (navContext != null && navContext.mounted) {
                        SleraToast.error(
                          navContext,
                          t.errorSomethingWentWrong,
                        );
                      }
                    }
                  }
                : () => router.go(RouteNames.activity),
          );
        }
        // Show 5-second Plate composer after a small delay (signed-in users only).
        // Cooking Mode and post-cook completion stay ad-free.
        Future.delayed(AppAnimations.slow, () async {
          final navContext = router.configuration.navigatorKey.currentContext;
          if (isSignedIn && navContext != null && navContext.mounted) {
            await SharePlateSheet.show(
              navContext,
              recipeId: recipeId,
              recipeTitle: recipeTitle,
              startWithRating: true,
            );
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isFinishing = false);
      }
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
    final session = ref.watch(
      cookingProvider.select((s) => s.sessions[widget.recipe.id]),
    );
    final theme = Theme.of(context);
    final ext = AppThemeExtension.of(context);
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

    final screenClass = SleraBreakpoints.of(context);
    final isMini = screenClass.isMini;
    final isPhone = screenClass.isPhone;
    final alarmActionBg = AppColors.textOnPrimary.withValues(alpha: 0.18);

    List<Widget> buildAppBarActions() {
      if (!isPhone) {
        return [
          SleraIconButton.tonal(
            appIcon: AppIcons.textFormatSize,
            selected: session.largeTypeMode,
            color: isAlarmActive ? alarmActionBg : null,
            iconColor: isAlarmActive ? AppColors.textOnPrimary : null,
            tooltip: t.cookingLargeTypeMode,
            onPressed: () => ref
                .read(cookingProvider.notifier)
                .toggleLargeTypeMode(widget.recipe.id),
          ),
          const SizedBox(width: AppSpacing.sm),
          SleraIconButton.tonal(
            appIcon: session.handsFreeMode ? AppIcons.mic : AppIcons.micMuted,
            selected: session.handsFreeMode,
            color: isAlarmActive ? alarmActionBg : null,
            iconColor: isAlarmActive ? AppColors.textOnPrimary : null,
            tooltip: t.cookingHandsFreeMode,
            onPressed: () => ref
                .read(cookingProvider.notifier)
                .toggleHandsFreeMode(widget.recipe.id),
          ),
          const SizedBox(width: AppSpacing.sm),
          SleraIconButton.tonal(
            appIcon: AppIcons.tasteRescue,
            selected: true,
            color: isAlarmActive ? alarmActionBg : null,
            iconColor: isAlarmActive ? AppColors.textOnPrimary : ext.starColor,
            tooltip: t.tasteRescueTooltip,
            onPressed: () => TasteRescueSheet.show(
              context,
              recipe: widget.recipe,
              currentStepIndex: session.currentStepIndex,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          if (isAlarmActive) ...[
            SleraIconButton.tonal(
              appIcon: AppIcons.bellSlash,
              selected: true,
              color: alarmActionBg,
              onPressed: () => ref
                  .read(cookingProvider.notifier)
                  .dismissAlarm(widget.recipe.id),
              iconColor: AppColors.textOnPrimary,
              tooltip: t.dismissAlarm,
            ),
            const SizedBox(width: AppSpacing.sm),
          ],
          Consumer(
            builder: (context, ref, _) {
              final householdKey = ref.watch(currentUserHouseholdKeyProvider);
              final householdId = householdKey?.currentHouseholdId;
              if (!isSharedHouseholdId(householdId)) {
                return const SizedBox.shrink();
              }

              final groupCooksAsync = ref.watch(
                activeHouseholdGroupCooksProvider(householdId!),
              );

              final hasSession =
                  groupCooksAsync.value?.any(
                    (s) => s.recipeId == widget.recipe.id,
                  ) ??
                  false;

              if (hasSession) return const SizedBox.shrink();

              return Padding(
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                child: SleraIconButton.tonal(
                  appIcon: AppIcons.people,
                  color: isAlarmActive ? alarmActionBg : null,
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
          SleraIconButton.tonal(
            appIcon: AppIcons.close,
            color: isAlarmActive ? alarmActionBg : null,
            iconColor: isAlarmActive ? AppColors.textOnPrimary : null,
            tooltip: t.cancel,
            onPressed: () => _showCancelDialog(context, ref),
          ),
        ];
      }

      const buttonSize = SleraIconButtonSize.small;
      final gap = isMini ? AppSpacing.xs6 : AppSpacing.sm;
      return [
        if (isAlarmActive) ...[
          SleraIconButton.tonal(
            size: buttonSize,
            appIcon: AppIcons.bellSlash,
            selected: true,
            color: alarmActionBg,
            onPressed: () => ref
                .read(cookingProvider.notifier)
                .dismissAlarm(widget.recipe.id),
            iconColor: AppColors.textOnPrimary,
            tooltip: t.dismissAlarm,
          ),
          SizedBox(width: gap),
        ],
        if (!isMini) ...[
          SleraIconButton.tonal(
            size: buttonSize,
            appIcon: session.handsFreeMode ? AppIcons.mic : AppIcons.micMuted,
            selected: session.handsFreeMode,
            color: isAlarmActive ? alarmActionBg : null,
            iconColor: isAlarmActive ? AppColors.textOnPrimary : null,
            tooltip: t.cookingHandsFreeMode,
            onPressed: () => ref
                .read(cookingProvider.notifier)
                .toggleHandsFreeMode(widget.recipe.id),
          ),
          SizedBox(width: gap),
        ],
        if (!isMini || !isAlarmActive) ...[
          SleraIconButton.tonal(
            size: buttonSize,
            appIcon: AppIcons.tasteRescue,
            selected: true,
            color: isAlarmActive ? alarmActionBg : null,
            iconColor: isAlarmActive ? AppColors.textOnPrimary : ext.starColor,
            tooltip: t.tasteRescueTooltip,
            onPressed: () => TasteRescueSheet.show(
              context,
              recipe: widget.recipe,
              currentStepIndex: session.currentStepIndex,
            ),
          ),
          SizedBox(width: gap),
        ],
        Consumer(
          builder: (context, ref, _) {
            final householdKey = ref.watch(currentUserHouseholdKeyProvider);
            final householdId = householdKey?.currentHouseholdId;
            final canStartGroupCook =
                isSharedHouseholdId(householdId) &&
                !(ref
                        .watch(activeHouseholdGroupCooksProvider(householdId!))
                        .value
                        ?.any((s) => s.recipeId == widget.recipe.id) ??
                    false);

            return SleraHeaderPopupButton<String>(
              size: buttonSize,
              appIcon: AppIcons.more,
              tooltip: t.menu,
              color: isAlarmActive ? alarmActionBg : null,
              iconColor: isAlarmActive ? AppColors.textOnPrimary : null,
              onSelected: (value) async {
                switch (value) {
                  case 'largeType':
                    ref
                        .read(cookingProvider.notifier)
                        .toggleLargeTypeMode(widget.recipe.id);
                    break;
                  case 'handsFree':
                    ref
                        .read(cookingProvider.notifier)
                        .toggleHandsFreeMode(widget.recipe.id);
                    break;
                  case 'tasteRescue':
                    TasteRescueSheet.show(
                      context,
                      recipe: widget.recipe,
                      currentStepIndex: session.currentStepIndex,
                    );
                    break;
                  case 'groupCook':
                    final id = await ref
                        .read(groupCookControllerProvider)
                        .startSession(
                          recipeId: widget.recipe.id,
                          recipeTitle: widget.recipe.title,
                        );
                    if (id != null && context.mounted) {
                      SleraToast.success(context, t.groupCookStarted);
                    }
                    break;
                  case 'cancel':
                    _showCancelDialog(context, ref);
                    break;
                }
              },
              itemBuilder: (popupContext) => [
                PopupMenuItem<String>(
                  value: 'largeType',
                  child: Row(
                    children: [
                      AppIcon(
                        AppIcons.textFormatSize,
                        selected: session.largeTypeMode,
                        size: AppIconSize.inline,
                        color: session.largeTypeMode
                            ? ext.primaryText
                            : ext.textPrimary,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          t.cookingLargeTypeMode,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (session.largeTypeMode) ...[
                        const SizedBox(width: AppSpacing.xs),
                        AppIcon(
                          AppIcons.check,
                          size: AppIconSize.inline,
                          color: ext.primaryText,
                        ),
                      ],
                    ],
                  ),
                ),
                if (isMini)
                  PopupMenuItem<String>(
                    value: 'handsFree',
                    child: Row(
                      children: [
                        AppIcon(
                          session.handsFreeMode
                              ? AppIcons.mic
                              : AppIcons.micMuted,
                          selected: session.handsFreeMode,
                          size: AppIconSize.inline,
                          color: session.handsFreeMode
                              ? ext.primaryText
                              : ext.textPrimary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            t.cookingHandsFreeMode,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (session.handsFreeMode) ...[
                          const SizedBox(width: AppSpacing.xs),
                          AppIcon(
                            AppIcons.check,
                            size: AppIconSize.inline,
                            color: ext.primaryText,
                          ),
                        ],
                      ],
                    ),
                  ),
                if (isMini && isAlarmActive)
                  PopupMenuItem<String>(
                    value: 'tasteRescue',
                    child: Row(
                      children: [
                        AppIcon(
                          AppIcons.tasteRescue,
                          selected: true,
                          size: AppIconSize.inline,
                          color: ext.starColor,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            t.tasteRescueTooltip,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (canStartGroupCook)
                  PopupMenuItem<String>(
                    value: 'groupCook',
                    child: Row(
                      children: [
                        AppIcon(
                          AppIcons.people,
                          size: AppIconSize.inline,
                          color: ext.textPrimary,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            t.startGroupCook,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                PopupMenuItem<String>(
                  value: 'cancel',
                  child: Row(
                    children: [
                      AppIcon(
                        AppIcons.close,
                        size: AppIconSize.inline,
                        color: ext.errorText,
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          t.cancel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: ext.errorText),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ];
    }

    final stepCount = steps.length;
    final safeStepNumber = stepCount > 0
        ? (session.currentStepIndex.clamp(0, stepCount - 1) + 1)
        : 0;
    final progressValue = stepCount > 0
        ? (safeStepNumber / stepCount).clamp(0.0, 1.0)
        : 1.0;

    return PopScope(
      canPop: true,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) {
          ref.read(isCookingPageActiveProvider.notifier).state = false;
        }
      },
      child: Scaffold(
        appBar: SleraDesktopAppBar(
          glassColor: isAlarmActive ? AppColors.error.withValues(alpha: 0.88) : null,
          foregroundColor: isAlarmActive ? AppColors.textOnPrimary : null,
          sidePadding: isMini ? AppSpacing.sm : AppSpacing.screenPadding,
          actionGap: isMini ? AppSpacing.xs : AppSpacing.sm,
          leading: SleraBackButton(
            backgroundColor: isAlarmActive
                ? AppColors.textOnPrimary.withValues(alpha: 0.18)
                : null,
            color: isAlarmActive ? AppColors.textOnPrimary : null,
            onPressed: () {
              ref.read(isCookingPageActiveProvider.notifier).state = false;
              if (context.canPop()) {
                context.pop();
              } else {
                Navigator.of(context).maybePop();
              }
            },
          ),
          titleWidget: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                session.recipe.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.headline.copyWith(
                  color: isAlarmActive
                      ? AppColors.textOnPrimary
                      : ext.textPrimary,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                t.onboardingStepProgress(
                  safeStepNumber,
                  stepCount,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTypography.caption1.copyWith(
                  color: isAlarmActive
                      ? AppColors.textOnPrimary.withValues(alpha: 0.85)
                      : ext.textSecondary,
                ),
              ),
            ],
          ),
          actions: buildAppBarActions(),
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
            final stageHorizontalPadding = useWideStation
                ? AppSpacing.xxl
                : (isMini ? AppSpacing.screenPadding : AppSpacing.xl);
            final stepPadding = EdgeInsets.symmetric(
              horizontal: stageHorizontalPadding,
              vertical: isMini ? AppSpacing.md : AppSpacing.xl,
            );

            final cookingStage = Stack(
              key: _cookingHostStackKey,
              children: [
                GestureDetector(
                  onTap: useWideStation ? null : _minimizeSheet,
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    children: [
                      AppleLinearProgressIndicator(
                        value: progressValue,
                        backgroundColor: ext.surfaceAltColor,
                      ),
                      Consumer(
                        builder: (context, ref, _) {
                          final householdKey = ref.watch(
                            currentUserHouseholdKeyProvider,
                          );
                          final householdId = householdKey?.currentHouseholdId;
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
                                currentUserId: householdKey?.userId ?? '',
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

                      if (sharedVideoUrl != null) ...[
                        // Pinned persistent video header + slot stays anchored across
                        // steps and scrolls so playback never wiggles or scrolls away.
                        Column(
                          key: _cookingScrollViewportKey,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                AppSpacing.md,
                                AppSpacing.sm,
                                AppSpacing.md,
                                AppSpacing.xs,
                              ),
                              child: Row(
                                children: [
                                  if (activeStep?.videoTimestamp != null &&
                                      activeStep!.videoTimestamp! > 0) ...[
                                    SleraBadge(
                                      icon: AppIcons.timer,
                                      label: formatClipTimestampRange(
                                        activeStep.videoTimestamp,
                                        activeStep.videoEndTimestamp,
                                      ),
                                      tone: SleraBadgeTone.warning,
                                      compact: true,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                  ],
                                  Expanded(
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerRight,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Material(
                                              color: AppColors.transparent,
                                              child: InkWell(
                                                onTap: () => _stepMediaKey
                                                    .currentState
                                                    ?.restartFromTimestamp(),
                                                borderRadius:
                                                    AppRadius.pillRadius,
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal:
                                                            AppSpacing.sm,
                                                        vertical: AppSpacing.xs,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: ext.surfaceAltColor,
                                                    borderRadius:
                                                        AppRadius.pillRadius,
                                                    border: Border.all(
                                                      color: ext.borderHairline,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      AppIcon(
                                                        AppIcons.undo,
                                                        size: AppIconSize.xs,
                                                        color: ext.primaryText,
                                                      ),
                                                      const SizedBox(
                                                        width: AppSpacing.xs,
                                                      ),
                                                      Text(
                                                        t.videoReplayTooltip,
                                                        style: AppTypography
                                                            .caption1Emphasized
                                                            .copyWith(
                                                              color: ext
                                                                  .textPrimary,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                            const SizedBox(
                                              width: AppSpacing.xs,
                                            ),
                                            Material(
                                              color: AppColors.transparent,
                                              child: InkWell(
                                                onTap: _toggleCookingVideoSize,
                                                borderRadius:
                                                    AppRadius.pillRadius,
                                                child: Container(
                                                  padding:
                                                      const EdgeInsets.symmetric(
                                                        horizontal:
                                                            AppSpacing.sm,
                                                        vertical: AppSpacing.xs,
                                                      ),
                                                  decoration: BoxDecoration(
                                                    color: ext.surfaceAltColor,
                                                    borderRadius:
                                                        AppRadius.pillRadius,
                                                    border: Border.all(
                                                      color: ext.borderHairline,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      AppIcon.svg(
                                                        _isCookingVideoExpanded
                                                            ? SleraIcons
                                                                  .arrow_down_right
                                                            : SleraIcons
                                                                  .arrow_up_left,
                                                        size: AppIconSize.xs,
                                                        color: ext.primaryText,
                                                      ),
                                                      const SizedBox(
                                                        width: AppSpacing.xs,
                                                      ),
                                                      Text(
                                                        _isCookingVideoExpanded
                                                            ? t.cookingVideoCollapseTooltip
                                                            : t.cookingVideoExpandTooltip,
                                                        style: AppTypography
                                                            .caption1Emphasized
                                                            .copyWith(
                                                              color: ext
                                                                  .textPrimary,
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
                                  ),
                                ],
                              ),
                            ),
                            Builder(
                              builder: (context) {
                                final isPortrait =
                                    isPortraitSocialVideoUrl(sharedVideoUrl) ||
                                    (session.recipe.sourceUrl != null &&
                                        isPortraitSocialVideoUrl(
                                          session.recipe.sourceUrl!,
                                        ));
                                final maxAllowedHeight = math.max(
                                  160.0,
                                  constraints.maxHeight * 0.62,
                                );
                                final double inlineHeight;
                                if (isPortrait) {
                                  final minCollapsed =
                                      constraints.maxHeight < 560
                                      ? 160.0
                                      : 210.0;
                                  final maxCollapsed =
                                      constraints.maxHeight < 560
                                      ? 210.0
                                      : 270.0;
                                  final minExpanded = math.min(
                                    320.0,
                                    maxAllowedHeight,
                                  );
                                  inlineHeight = _isCookingVideoExpanded
                                      ? (useWideStation
                                            ? math.min(440.0, maxAllowedHeight)
                                            : (constraints.maxHeight * 0.54)
                                                  .clamp(
                                                    minExpanded,
                                                    maxAllowedHeight,
                                                  )
                                                  .toDouble())
                                      : (useWideStation
                                            ? math.min(300.0, maxAllowedHeight)
                                            : (constraints.maxHeight * 0.34)
                                                  .clamp(
                                                    math.min(
                                                      minCollapsed,
                                                      maxCollapsed,
                                                    ),
                                                    maxCollapsed,
                                                  )
                                                  .toDouble());
                                } else {
                                  final baseWidth = useWideStation
                                      ? 560.0
                                      : math.max(
                                          240.0,
                                          constraints.maxWidth -
                                              AppSpacing.md * 2,
                                        );
                                  final maxLandscape = math.min(
                                    _isCookingVideoExpanded ? 320.0 : 230.0,
                                    maxAllowedHeight,
                                  );
                                  final minLandscape = math.min(
                                    isMini ? 150.0 : 180.0,
                                    maxLandscape,
                                  );
                                  inlineHeight = (baseWidth * (9 / 16))
                                      .clamp(minLandscape, maxLandscape)
                                      .toDouble();
                                }
                                return Padding(
                                  padding: EdgeInsets.fromLTRB(
                                    _isCookingVideoExpanded && isPortrait
                                        ? AppSpacing.sm
                                        : AppSpacing.md,
                                    AppSpacing.xs,
                                    _isCookingVideoExpanded && isPortrait
                                        ? AppSpacing.sm
                                        : AppSpacing.md,
                                    AppSpacing.xs,
                                  ),
                                  child: ConstrainedBox(
                                    constraints: BoxConstraints(
                                      maxWidth: useWideStation
                                          ? 560
                                          : double.infinity,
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
                          ],
                        ),
                        Expanded(
                          child: SingleChildScrollView(
                            controller: _cookingStageScrollController,
                            physics: const BouncingScrollPhysics(
                              parent: AlwaysScrollableScrollPhysics(),
                            ),
                            padding: EdgeInsets.only(bottom: bottomInset),
                            child: Column(
                              children: [
                                if (activeStep != null)
                                  Padding(
                                    padding: EdgeInsets.symmetric(
                                      horizontal: stageHorizontalPadding,
                                      vertical: AppSpacing.md,
                                    ),
                                    child: AnimatedSwitcher(
                                      duration: AppAnimations.fast,
                                      child: KeyedSubtree(
                                        key: ValueKey<int>(
                                          session.currentStepIndex,
                                        ),
                                        child: _buildStepInstructionContent(
                                          theme: theme,
                                          ext: ext,
                                          t: t,
                                          session: session,
                                          stepIndex: session.currentStepIndex,
                                          step: activeStep,
                                          useWideStation: useWideStation,
                                        ),
                                      ),
                                    ),
                                  ),
                                if (session.timers.isNotEmpty) ...[
                                  const SizedBox(height: AppSpacing.xs),
                                  CookingTimer(recipeId: widget.recipe.id),
                                ],
                                if (session.handsFreeMode) ...[
                                  if (steps.isEmpty ||
                                      session.currentStepIndex >=
                                          steps.length - 1) ...[
                                    const SizedBox(height: AppSpacing.md),
                                    _buildStepNavigationRow(
                                      ext: ext,
                                      t: t,
                                      session: session,
                                      steps: steps,
                                      isAlarmActive: isAlarmActive,
                                      useWideStation: useWideStation,
                                      padding: EdgeInsets.symmetric(
                                        horizontal: stageHorizontalPadding,
                                      ),
                                    ),
                                  ],
                                  SizedBox(height: handsFreeSpacer),
                                ] else ...[
                                  const SizedBox(height: AppSpacing.lg),
                                  _buildStepNavigationRow(
                                    ext: ext,
                                    t: t,
                                    session: session,
                                    steps: steps,
                                    isAlarmActive: isAlarmActive,
                                    useWideStation: useWideStation,
                                    padding: EdgeInsets.symmetric(
                                      horizontal: stageHorizontalPadding,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                      ] else ...[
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
                              final stepSpecificVideos = step.videoUrls
                                  .toList(growable: false);
                              final hasStepMedia =
                                  step.imageUrls.isNotEmpty ||
                                  stepSpecificVideos.isNotEmpty;
                              final isCurrentStep =
                                  index == session.currentStepIndex;

                              return SingleChildScrollView(
                                controller: _getScrollController(index),
                                padding: stepPadding,
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    if (hasStepMedia) ...[
                                      RepaintBoundary(
                                        child: StepVideoSync(
                                          key: isCurrentStep
                                              ? _stepMediaKey
                                              : null,
                                          imageUrls: step.imageUrls,
                                          videoUrls: stepSpecificVideos,
                                          fallbackSourceUrl:
                                              session.recipe.sourceUrl,
                                          videoTimestamp: step.videoTimestamp,
                                          videoEndTimestamp:
                                              step.videoEndTimestamp,
                                          enforceClipEnd: false,
                                          compactPortrait: !useWideStation,
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.md),
                                    ],
                                    _buildStepInstructionContent(
                                      theme: theme,
                                      ext: ext,
                                      t: t,
                                      session: session,
                                      stepIndex: index,
                                      step: step,
                                      useWideStation: useWideStation,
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
                          if (steps.isEmpty ||
                              session.currentStepIndex >= steps.length - 1) ...[
                            const SizedBox(height: AppSpacing.md),
                            _buildStepNavigationRow(
                              ext: ext,
                              t: t,
                              session: session,
                              steps: steps,
                              isAlarmActive: isAlarmActive,
                              useWideStation: useWideStation,
                              padding: EdgeInsets.symmetric(
                                horizontal: stageHorizontalPadding,
                              ),
                            ),
                          ],
                          SizedBox(height: handsFreeSpacer),
                        ] else ...[
                          const SizedBox(height: AppSpacing.xl),
                          _buildStepNavigationRow(
                            ext: ext,
                            t: t,
                            session: session,
                            steps: steps,
                            isAlarmActive: isAlarmActive,
                            useWideStation: useWideStation,
                            padding: EdgeInsets.fromLTRB(
                              stageHorizontalPadding,
                              0,
                              stageHorizontalPadding,
                              bottomInset,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                ),
                if (sharedVideoUrl != null)
                  ValueListenableBuilder<({Rect slotRect, double viewportTop})?>(
                    valueListenable: _cookingVideoGeometryNotifier,
                    builder: (context, videoGeo, _) {
                      final screenSize = MediaQuery.sizeOf(context);
                      final targetVisible = videoGeo != null;
                      final targetRect =
                          videoGeo?.slotRect ??
                          Rect.fromLTWH(0, -300, screenSize.width, 240);
                      final viewportTop = videoGeo?.viewportTop ?? 0.0;
                      final stableStepVideo = RepaintBoundary(
                        child: StepVideoSync(
                          key: _stepMediaKey,
                          imageUrls: const [],
                          videoUrls: const [],
                          fallbackVideoUrl: sharedVideoUrl,
                          fallbackSourceUrl: session.recipe.sourceUrl,
                          videoTimestamp: activeStep?.videoTimestamp,
                          enforceClipEnd: false,
                          autoActivateEmbed: true,
                          compactPortrait: !useWideStation,
                          fillFrame: true,
                          fillAvailableWidth:
                              _isCookingVideoExpanded && !useWideStation,
                          borderRadius: BorderRadius.circular(AppRadius.xl),
                          showTimestampBadge: false,
                          height: targetRect.height,
                        ),
                      );
                      return ValueListenableBuilder<double>(
                        valueListenable: _sheetExtentNotifier,
                        child: stableStepVideo,
                        builder: (context, sheetExtent, cachedVideo) {
                          final clampedExtent = sheetExtent.clamp(
                            collapsedSheetFraction,
                            _kCookingSheetMaxFraction,
                          );
                          final sheetTopY =
                              constraints.maxHeight * (1.0 - clampedExtent);
                          final maxBottom = (!useWideStation && kIsWeb)
                              ? math.min(targetRect.bottom, sheetTopY)
                              : targetRect.bottom;
                          final clippedTop = math.max(
                            viewportTop,
                            targetRect.top,
                          );
                          final clippedBottom = math.min(
                            targetRect.bottom,
                            maxBottom,
                          );
                          final visibleHeight = math.max(
                            0.0,
                            clippedBottom - clippedTop,
                          );
                          final topCropOffset = clippedTop - targetRect.top;

                          return Positioned(
                            left: targetRect.left,
                            top: clippedTop,
                            width: targetRect.width,
                            height: visibleHeight,
                            child: Offstage(
                              offstage: !targetVisible || visibleHeight < 24.0,
                              child: ClipRect(
                                child: OverflowBox(
                                  alignment: Alignment.topCenter,
                                  minWidth: targetRect.width,
                                  maxWidth: targetRect.width,
                                  minHeight: targetRect.height,
                                  maxHeight: targetRect.height,
                                  child: Transform.translate(
                                    offset: Offset(0, -topCropOffset),
                                    child: cachedVideo,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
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
                      final inactive = session.timers
                          .where((t) => !t.isRunning && t.currentRemaining > 0)
                          .firstOrNull;
                      if (inactive == null) return;
                      ref
                          .read(cookingProvider.notifier)
                          .toggleTimer(widget.recipe.id, inactive.id);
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
                      final inactive = session.timers
                          .where((t) => !t.isRunning && t.currentRemaining > 0)
                          .firstOrNull;
                      if (inactive == null) return;
                      ref
                          .read(cookingProvider.notifier)
                          .toggleTimer(widget.recipe.id, inactive.id);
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
                    child: IgnorePointer(
                      child: AnimatedBuilder(
                        animation: _alarmController,
                        builder: (context, child) => Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: AppColors.error.withValues(
                                alpha: _alarmController.value,
                              ),
                              width: 8,
                            ),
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
                        onToggle: _toggleIngredientsSheet,
                      );
                    },
                  ),
              ],
            );

            // Keep cookingStage under an invariant Row -> Expanded path across
            // responsive breakpoint transitions so the shared video never reparents.
            final panelWidth = constraints.maxWidth >= 1100 ? 380.0 : 320.0;
            return Row(
              children: [
                Expanded(child: cookingStage),
                if (useWideStation) ...[
                  VerticalDivider(
                    width: 1,
                    color: ext.dividerColor,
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
              ],
            );
          },
        ),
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
    this.onToggle,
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
  final VoidCallback? onToggle;
  final double minChildSize;
  final double maxChildSize;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final isMini = SleraBreakpoints.of(context).isMini;
    final sheetHorizontalPadding = isMini
        ? AppSpacing.screenPadding
        : AppSpacing.xl;
    final scaledTitleHeight = MediaQuery.textScalerOf(context).scale(32.0);
    final minExpandedLayoutHeight = 32.0 + math.max(36.0, scaledTitleHeight);

    final header = GestureDetector(
      onTap: onToggle ?? onClose,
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
                color: ext.textTertiary.withValues(alpha: 0.4),
                borderRadius: AppRadius.pillRadius,
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: sheetHorizontalPadding),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    t.ingredients,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.title3Emphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ),
                AnimatedBuilder(
                  animation: sheetController,
                  builder: (context, _) {
                    final isExpanded =
                        sheetController.isAttached &&
                        sheetController.size > (minChildSize + 0.08);
                    return SleraIconButton.ghost(
                      appIcon: isExpanded
                          ? AppIcons.chevronDown
                          : AppIcons.chevronUp,
                      size: SleraIconButtonSize.small,
                      onPressed: onToggle ?? onClose,
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        boxShadow: isDark ? AppShadows.floatingNavDark : AppShadows.modal,
        borderRadius: AppRadius.sheetRadius,
      ),
      child: Material(
        color: ext.surfaceElevatedColor,
        borderRadius: AppRadius.sheetRadius,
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
                    horizontalPadding: sheetHorizontalPadding,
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
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return Material(
      color: ext.cardColor,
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
                style: AppTypography.title3Emphasized.copyWith(
                  color: ext.textPrimary,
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
    final ext = AppThemeExtension.of(context);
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
              color: isChecked ? ext.textSecondary : ext.textPrimary,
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
                        style: AppTypography.caption1.copyWith(
                          color: ext.textSecondary,
                        ),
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

  String get aiHelpSignIn => _id
      ? 'Masuk dulu untuk memakai bantuan suara AI.'
      : 'Sign in first to use AI voice help.';

  String get aiHelpInsufficientCredits => _id
      ? 'Kredit AI kamu tidak cukup untuk bantuan suara ini.'
      : 'Not enough AI credits for voice help.';

  String get aiHelpDailyGuardrail => _id
      ? 'Batas keamanan AI hari ini sudah tercapai. Coba lagi besok.'
      : 'Today AI safety limit reached. Try again tomorrow.';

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
  final t = AppLocalizations.of(context)!;
  var servings = (defaultServings > 1 ? 1 : defaultServings).clamp(1, 12).toInt();
  return AdaptiveDialog.show<int>(
    context,
    title: t.leftoversSaveTitle,
    contentWidget: StatefulBuilder(
      builder: (dialogContext, setDialogState) {
        final ext = AppThemeExtension.of(dialogContext);
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              t.leftoversSaveMessage,
              style: AppTypography.subheadline.copyWith(
                color: ext.textSecondary,
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: [
                Expanded(
                  child: Text(
                    t.servings,
                    style: AppTypography.body.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ),
                SleraIconButton.ghost(
                  size: SleraIconButtonSize.small,
                  appIcon: AppIcons.removeCircle,
                  onPressed: servings > 1
                      ? () => setDialogState(() => servings--)
                      : null,
                ),
                Text(
                  '$servings',
                  style: AppTypography.headline
                      .copyWith(color: ext.textPrimary)
                      .tabularFigures(),
                ),
                SleraIconButton.ghost(
                  size: SleraIconButtonSize.small,
                  appIcon: AppIcons.addCircle,
                  onPressed: servings < 12
                      ? () => setDialogState(() => servings++)
                      : null,
                ),
              ],
            ),
          ],
        );
      },
    ),
    actions: [
      AdaptiveDialogAction(
        onAction: (dialogContext) =>
            Navigator.of(dialogContext, rootNavigator: true).pop(0),
        child: Text(t.leftoversNone),
      ),
      AdaptiveDialogAction(
        onAction: (dialogContext) =>
            Navigator.of(dialogContext, rootNavigator: true).pop(null),
        child: Text(t.cancel),
      ),
      AdaptiveDialogAction(
        isDefault: true,
        onAction: (dialogContext) =>
            Navigator.of(dialogContext, rootNavigator: true).pop(servings),
        child: Text(t.save),
      ),
    ],
  );
}
