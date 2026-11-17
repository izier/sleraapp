import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/inputs/unified_item_sheet.dart';
import '../../../../shared/widgets/inputs/voice_item_batch_review_sheet.dart';
import '../../../../shared/widgets/inputs/voice_item_capture_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../pantry/domain/entities/confidence_level.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../shopping/presentation/providers/shopping_list_provider.dart';

/// Shared voice-to-inventory capture flow for Pantry and Shopping surfaces.
/// Reuses [VoiceItemCaptureSheet] and [VoiceItemBatchReviewSheet].
Future<void> runKitchenVoiceAddFlow(
  BuildContext context,
  WidgetRef ref, {
  required bool isShopping,
  VoidCallback? onViewList,
  String? viewRoute,
}) async {
  final t = AppLocalizations.of(context)!;
  final user = ref.read(authStateProvider).value;
  if (user == null) {
    SleraToast.info(context, t.guestActionRequiresSignIn);
    return;
  }

  if (!FeatureGate.checkOrPrompt(context, ref, AppFeature.voiceItemCapture)) {
    return;
  }

  final locale = Localizations.localeOf(context);
  final transcript = await VoiceItemCaptureSheet.show(
    context: context,
    languageCode: locale.languageCode,
  );
  if (!context.mounted || transcript == null || transcript.trim().isEmpty) {
    return;
  }

  final parsedBatch = UnitConverter.parseSmartBatch(transcript);
  final itemsToReview = parsedBatch.isNotEmpty
      ? parsedBatch
      : [UnitConverter.parseSmart(transcript)];

  final reviewedItems = await VoiceItemBatchReviewSheet.show(
    context: context,
    title: isShopping ? t.shoppingAddItem : t.pantryAddSheetTitle,
    items: [
      for (final parsed in itemsToReview)
        UnifiedItemData(
          name: parsed.name,
          quantity: parsed.quantity,
          unit: parsed.unit,
          status: parsed.unit.isNotEmpty ? 1.0 : 0.5,
          price: parsed.price,
          isRemove: parsed.isRemove,
        ),
    ],
    source: 'voice',
  );
  if (!context.mounted || reviewedItems == null || reviewedItems.isEmpty) {
    return;
  }

  if (isShopping) {
    final shoppingCtrl = ref.read(shoppingListControllerProvider);
    var added = 0;
    for (final item in reviewedItems) {
      if (item.name.trim().isEmpty) continue;
      await shoppingCtrl.addItem(
        name: item.name.toLowerCase(),
        quantity: item.unit.isNotEmpty
            ? '${item.quantity == item.quantity.toInt() ? item.quantity.toInt() : item.quantity} ${item.unit}'
            : '${item.quantity == item.quantity.toInt() ? item.quantity.toInt() : item.quantity}',
      );
      added++;
    }
    if (context.mounted && added > 0) {
      SleraToast.success(
        context,
        t.shoppingRecipeIngredientsAdded(added),
        actionLabel: (onViewList != null || viewRoute != null)
            ? t.tapToView
            : null,
        onAction: onViewList,
        openRoute: onViewList == null ? viewRoute : null,
      );
    }
    return;
  }

  try {
    final householdId = await resolvePantryHouseholdId(user);
    final pantryRepo = ref.read(pantryRepositoryProvider);
    var added = 0;
    for (final item in reviewedItems) {
      if (item.name.trim().isEmpty) continue;
      await pantryRepo.appendSmartParseAdd(
        userId: user.id,
        householdId: householdId,
        actorUserId: user.id,
        draft: (
          name: item.name.toLowerCase(),
          amount: item.quantity,
          unit: item.unit,
          confidence: ConfidenceLevel.high,
        ),
      );
      added++;
    }
    if (context.mounted && added > 0) {
      SleraToast.success(
        context,
        t.pantryItemAdded,
        actionLabel: (onViewList != null || viewRoute != null)
            ? t.tapToView
            : null,
        onAction: onViewList,
        openRoute: onViewList == null ? viewRoute : null,
      );
    }
  } catch (_) {
    if (context.mounted) {
      SleraToast.error(context, t.errorSomethingWentWrong);
    }
  }
}
