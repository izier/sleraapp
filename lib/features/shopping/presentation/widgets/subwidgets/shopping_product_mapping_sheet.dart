import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:slera/app/theme/tokens/app_colors.dart';
import 'package:slera/app/theme/tokens/app_spacing.dart';
import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:slera/features/auth/presentation/providers/auth_provider.dart';
import 'package:slera/features/nutrition/domain/entities/sku_match_result.dart';
import 'package:slera/features/nutrition/domain/services/sku_intelligence_service.dart';
import 'package:slera/features/nutrition/presentation/widgets/sku_pos_verification_card.dart';
import 'package:slera/features/shopping/domain/entities/shopping_item.dart';
import 'package:slera/features/shopping/domain/services/ingredient_lookup_service.dart';
import 'package:slera/features/shopping/presentation/providers/shopping_list_provider.dart';
import 'package:slera/l10n/app_localizations.dart';
import 'package:slera/shared/utils/string_utils.dart';
import 'package:slera/shared/widgets/loading/loading_widgets.dart';

class ProductMappingSheet extends ConsumerStatefulWidget {
  const ProductMappingSheet({super.key, required this.item});
  final ShoppingListItem item;

  @override
  ConsumerState<ProductMappingSheet> createState() =>
      _ProductMappingSheetState();
}

class _ProductMappingSheetState extends ConsumerState<ProductMappingSheet> {
  late final TextEditingController _searchController;
  late Future<List<IngredientLookupResult>> _lookupFuture;
  Future<SkuMatchResult>? _skuMatchFuture;
  Timer? _searchDebounce;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.item.name);
    _lookupFuture = _searchIngredients(widget.item.name);

    final store = widget.item.storeName;
    if (store != null && store.isNotEmpty) {
      _skuMatchFuture = ref
          .read(skuIntelligenceServiceProvider)
          .matchReceiptLineItem(
            rawLine: widget.item.name,
            storeNameOrChain: store,
            price: widget.item.price,
            city: widget.item.city,
          );
    }
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;

    return FutureBuilder<List<IngredientLookupResult>>(
      future: _lookupFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SizedBox(
            height: 200,
            child: Center(child: AppleLoadingIndicator()),
          );
        }

        final ingredients = snapshot.data ?? const <IngredientLookupResult>[];

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t.resolveMappingMessage(widget.item.name.capitalizeAll()),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            if (_skuMatchFuture != null)
              FutureBuilder<SkuMatchResult>(
                future: _skuMatchFuture,
                builder: (context, matchSnap) {
                  final match = matchSnap.data;
                  if (match == null || match.matchedSku == null) {
                    return const SizedBox.shrink();
                  }

                  return SkuPosVerificationCard(
                    rawLine: match.rawLine,
                    storeName: match.storeChain,
                    suggestedSku: match.matchedSku!,
                    observedPrice: match.observedPrice ?? widget.item.price,
                    currency: widget.item.currency,
                    confidence: match.confidenceScore,
                    isSubmitting: _isSubmitting,
                    onConfirm: () => _confirmStorePosAlias(match),
                  );
                },
              ),
            const SizedBox(height: AppSpacing.md),
            SearchBar(
              controller: _searchController,
              leading: const Icon(CupertinoIcons.search, size: 18),
              hintText: t.searchTitle,
              onChanged: _onSearchChanged,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Divider(),
            if (ingredients.isEmpty)
              SizedBox(
                height: 160,
                child: Center(
                  child: Text(
                    t.noIngredientsSeededYet,
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              )
            else
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: ingredients.length,
                  itemBuilder: (context, idx) {
                    final ingredient = ingredients[idx];
                    final category = ingredient.category;

                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Container(
                        padding: const EdgeInsets.all(AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer.withValues(
                            alpha: 0.2,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          category == 'Protein'
                              ? CupertinoIcons.sparkles
                              : CupertinoIcons.tag,
                          color: theme.colorScheme.primary,
                          size: 18,
                        ),
                      ),
                      title: Text(
                        ingredient.displayName,
                        style: AppTypography.labelMedium,
                      ),
                      subtitle: Text(category, style: AppTypography.caption1),
                      onTap: _isSubmitting
                          ? null
                          : () => _mapItem(ingredient.id),
                    );
                  },
                ),
              ),
          ],
        );
      },
    );
  }

  Future<List<IngredientLookupResult>> _searchIngredients(String query) {
    return IngredientLookupService(
      FirebaseFirestore.instance,
    ).search(query: query);
  }

  void _onSearchChanged(String value) {
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 250), () {
      if (!mounted) return;
      setState(() {
        _lookupFuture = _searchIngredients(value);
      });
    });
  }

  Future<void> _confirmStorePosAlias(SkuMatchResult match) async {
    final sku = match.matchedSku;
    if (sku == null) return;

    setState(() => _isSubmitting = true);
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context)!;
    final user = ref.read(authStateProvider).value;

    try {
      if (user != null) {
        await ref
            .read(skuIntelligenceServiceProvider)
            .confirmStorePosAlias(
              skuId: sku.id,
              storeChain: match.storeChain,
              rawLine: match.rawLine,
              price: match.observedPrice ?? widget.item.price ?? 0.0,
              userId: user.id,
              city: widget.item.city,
              venueName: widget.item.storeName,
              storeType: widget.item.storeType,
            );
      }

      await ref
          .read(shoppingListControllerProvider)
          .resolveMapping(item: widget.item, ingredientId: sku.ingredientId);

      if (mounted) {
        Navigator.pop(context);
        messenger.showSnackBar(
          SnackBar(
            content: Text(t.storeFormatSavedSuccess),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(t.resolveMappingError(e.toString())),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _mapItem(String ingredientId) async {
    setState(() => _isSubmitting = true);
    final messenger = ScaffoldMessenger.of(context);
    final t = AppLocalizations.of(context)!;
    try {
      await ref
          .read(shoppingListControllerProvider)
          .resolveMapping(item: widget.item, ingredientId: ingredientId);
      if (mounted) {
        Navigator.pop(context);
        messenger.showSnackBar(
          SnackBar(
            content: Text(t.resolveMappingSuccess),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
            content: Text(t.resolveMappingError(e.toString())),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
