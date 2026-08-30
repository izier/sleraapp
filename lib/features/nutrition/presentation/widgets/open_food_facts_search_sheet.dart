import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/barcode_scanner_view.dart';
import '../providers/nutrition_providers.dart';
import 'nutriscore_badge.dart';
import 'scanned_product_modal.dart';

/// Modal sheet to search OpenFoodFacts database and inspect products.
class OpenFoodFactsSearchSheet extends ConsumerStatefulWidget {
  const OpenFoodFactsSearchSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const OpenFoodFactsSearchSheet(),
    );
  }

  @override
  ConsumerState<OpenFoodFactsSearchSheet> createState() => _OpenFoodFactsSearchSheetState();
}

class _OpenFoodFactsSearchSheetState extends ConsumerState<OpenFoodFactsSearchSheet> {
  final _searchController = TextEditingController();
  Timer? _debounce;

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  void _onSearchChanged(String query) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      ref.read(openFoodFactsSearchQueryProvider.notifier).state = query;
    });
  }

  void _scanBarcode(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => BarcodeScannerView(
          onBarcodeDetected: (barcode) async {
            Navigator.of(context).pop();
            final service = ref.read(nutritionOpenFoodFactsServiceProvider);
            final product = await service.lookupBarcode(barcode);
            if (product != null && mounted) {
              ScannedProductModal.show(this.context, product);
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final searchResultsAsync = ref.watch(openFoodFactsSearchResultsProvider);
    final query = ref.watch(openFoodFactsSearchQueryProvider);

    return Container(
      decoration: BoxDecoration(
        color: theme.scaffoldBackgroundColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom + AppSpacing.md,
      ),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      child: Column(
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Search Bar + Barcode Scanner Shortcut
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
            child: Row(
              children: [
                Expanded(
                  child: CupertinoSearchTextField(
                    controller: _searchController,
                    placeholder: t.openFoodFactsSearchHint,
                    style: TextStyle(color: theme.colorScheme.onSurface),
                    onChanged: _onSearchChanged,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                IconButton.filledTonal(
                  icon: const Icon(CupertinoIcons.barcode_viewfinder),
                  tooltip: t.scanBarcode,
                  onPressed: () => _scanBarcode(context),
                ),
              ],
            ),
          ),

          const SizedBox(height: AppSpacing.sm),

          // Results List
          Expanded(
            child: query.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(AppSpacing.xl),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            CupertinoIcons.search,
                            size: 48,
                            color: theme.colorScheme.onSurfaceVariant.withValues(alpha: 0.4),
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            t.scanBarcodePrompt,
                            textAlign: TextAlign.center,
                            style: AppTypography.subheadline.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : searchResultsAsync.when(
                    data: (products) {
                      if (products.isEmpty) {
                        return Center(
                          child: Text(
                            t.productNotFoundTryManual,
                            style: AppTypography.subheadline.copyWith(
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.sm),
                        itemCount: products.length,
                        separatorBuilder: (_, _) => const Divider(height: 1),
                        itemBuilder: (context, index) {
                          final product = products[index];

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(vertical: 4),
                            leading: product.imageUrl != null
                                ? ClipRRect(
                                    borderRadius: AppRadius.cardRadius,
                                    child: CachedNetworkImage(
                                      imageUrl: product.imageUrl!,
                                      width: 48,
                                      height: 48,
                                      fit: BoxFit.contain,
                                    ),
                                  )
                                : Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.surfaceContainerHighest,
                                      borderRadius: AppRadius.cardRadius,
                                    ),
                                    child: const Icon(CupertinoIcons.cube_box, size: 24),
                                  ),
                            title: Text(
                              product.name,
                              style: AppTypography.bodyEmphasized,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Row(
                              children: [
                                if (product.brand != null)
                                  Expanded(
                                    child: Text(
                                      product.brand!,
                                      style: AppTypography.caption1.copyWith(
                                        color: theme.colorScheme.primary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                if (product.nutriScore != null)
                                  NutriScoreBadge(grade: product.nutriScore!, size: NutriScoreSize.small),
                              ],
                            ),
                            trailing: const Icon(CupertinoIcons.chevron_right, size: 16),
                            onTap: () => ScannedProductModal.show(context, product),
                          );
                        },
                      );
                    },
                    loading: () => const Center(child: AppleLoadingIndicator()),
                    error: (err, _) => Center(
                      child: Text(
                        t.errorSomethingWentWrong,
                        style: AppTypography.subheadline.copyWith(color: theme.colorScheme.error),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
