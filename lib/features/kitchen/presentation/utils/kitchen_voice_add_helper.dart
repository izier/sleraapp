import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/utils/unit_converter.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/inputs/text_item_batch_capture_sheet.dart';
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
  if (!requireSignedInUser(context, ref)) return;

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

  await _reviewAndCommitKitchenBatch(
    context,
    ref,
    rawText: transcript,
    source: 'voice',
    isShopping: isShopping,
    onViewList: onViewList,
    viewRoute: viewRoute,
  );
}

/// Shared text-batch-to-inventory capture flow for Pantry and Shopping surfaces.
Future<void> runKitchenTextBatchAddFlow(
  BuildContext context,
  WidgetRef ref, {
  required bool isShopping,
  VoidCallback? onViewList,
  String? viewRoute,
}) async {
  if (!requireSignedInUser(context, ref)) return;

  final text = await TextItemBatchCaptureSheet.show(
    context: context,
    isShopping: isShopping,
  );
  if (!context.mounted || text == null || text.trim().isEmpty) {
    return;
  }

  await _reviewAndCommitKitchenBatch(
    context,
    ref,
    rawText: text,
    source: 'text',
    isShopping: isShopping,
    onViewList: onViewList,
    viewRoute: viewRoute,
  );
}

Future<void> _reviewAndCommitKitchenBatch(
  BuildContext context,
  WidgetRef ref, {
  required String rawText,
  required String source,
  required bool isShopping,
  VoidCallback? onViewList,
  String? viewRoute,
}) async {
  final t = AppLocalizations.of(context)!;
  final user = ref.read(authStateProvider).value;
  if (user == null) {
    requireSignedInUser(context, ref);
    return;
  }

  final parsedBatch = UnitConverter.parseSmartBatch(rawText);
  final itemsToReview = parsedBatch.isNotEmpty
      ? parsedBatch
      : [UnitConverter.parseSmart(rawText)];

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
    source: source,
  );
  if (!context.mounted || reviewedItems == null || reviewedItems.isEmpty) {
    return;
  }

  if (isShopping) {
    final shoppingCtrl = ref.read(shoppingListControllerProvider);
    final inputs = [
      for (final item in reviewedItems)
        if (item.name.trim().isNotEmpty)
          (
            name: item.name.toLowerCase(),
            quantity: item.unit.isNotEmpty
                ? '${item.quantity == item.quantity.toInt() ? item.quantity.toInt() : item.quantity} ${item.unit}'
                : '${item.quantity == item.quantity.toInt() ? item.quantity.toInt() : item.quantity}',
            category: null,
            storageType: null,
            price: null,
            currency: null,
            ingredientId: null,
            needsMapping: null,
          ),
    ];
    final added = await shoppingCtrl.addItems(inputs);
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
    final itemsToAdd = reviewedItems
        .where((item) => item.name.trim().isNotEmpty)
        .toList(growable: false);
    const batchSize = 6;
    for (var i = 0; i < itemsToAdd.length; i += batchSize) {
      final chunk = itemsToAdd.sublist(
        i,
        (i + batchSize) < itemsToAdd.length ? (i + batchSize) : itemsToAdd.length,
      );
      await Future.wait(
        chunk.map(
          (item) => pantryRepo.appendSmartParseAdd(
            userId: user.id,
            householdId: householdId,
            actorUserId: user.id,
            draft: (
              name: item.name.toLowerCase(),
              amount: item.quantity,
              unit: item.unit,
              confidence: ConfidenceLevel.high,
            ),
          ),
        ),
      );
    }
    final added = itemsToAdd.length;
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
