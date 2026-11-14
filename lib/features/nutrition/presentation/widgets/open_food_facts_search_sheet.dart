import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/barcode_scanner_view.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/inputs/app_search_bar.dart';
import '../../../search/domain/entities/search_history_entry.dart';
import '../../../search/presentation/providers/search_history_provider.dart';
import '../../../search/presentation/widgets/search_suggestions_view.dart';
import '../providers/nutrition_providers.dart';
import 'nutriscore_badge.dart';
import 'scanned_product_modal.dart';

/// Modal sheet to search OpenFoodFacts database and inspect products.
class OpenFoodFactsSearchSheet extends ConsumerStatefulWidget {
  const OpenFoodFactsSearchSheet({super.key});

  static Future<void> show(BuildContext context) {
    return AppBottomSheet.show<void>(
      context: context,
      scrollable: false,
      maxHeightFactor: 0.88,
      child: const OpenFoodFactsSearchSheet(),
    );
  }

  @override
  ConsumerState<OpenFoodFactsSearchSheet> createState() => _OpenFoodFactsSearchSheetState();
}

class _OpenFoodFactsSearchSheetState extends ConsumerState<OpenFoodFactsSearchSheet> {
  final _searchController = TextEditingController();
  final _searchFocusNode = FocusNode();
  Timer? _debounce;

  @override
  void dispose() {
    _searchFocusNode.dispose();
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
              await ScannedProductModal.show(this.context, product);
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

    final screenHeight = MediaQuery.sizeOf(context).height;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;
    final availableHeight = (screenHeight * 0.88) - bottomInset - 40;
    final effectiveHeight = availableHeight.clamp(240.0, screenHeight * 0.8);

    return SizedBox(
      height: effectiveHeight,
      child: Column(
        children: [
          // Search Bar + Barcode Scanner Shortcut
          Row(
            children: [
              Expanded(
                child: AppSearchBar(
                  controller: _searchController,
                  focusNode: _searchFocusNode,
                  hintText: t.openFoodFactsSearchHint,
                  onChanged: _onSearchChanged,
                  onSubmitted: (text) {
                    final trimmed = text.trim();
                    if (trimmed.isNotEmpty) {
                      ref
                          .read(
                            searchHistoryProvider(
                              SearchScope.openFoodFacts,
                            ).notifier,
                          )
                          .addQuery(trimmed);
                    }
                    _searchFocusNode.unfocus();
                  },
                  onClear: () {
                    ref.read(openFoodFactsSearchQueryProvider.notifier).state = '';
                  },
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              SleraIconButton.tonal(
                appIcon: AppIcons.barcode,
                tooltip: t.scanBarcode,
                onPressed: () => _scanBarcode(context),
              ),
            ],
          ),

          const SizedBox(height: AppSpacing.sm),

          // Results List or Suggestions
          Expanded(
            child: query.isEmpty
                ? SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SearchSuggestionsView(
                          scope: SearchScope.openFoodFacts,
                          query: '',
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.xs,
                            vertical: AppSpacing.xs,
                          ),
                          onSelect: (selected) {
                            _searchController.text = selected;
                            _searchFocusNode.unfocus();
                            ref
                                .read(
                                  searchHistoryProvider(
                                    SearchScope.openFoodFacts,
                                  ).notifier,
                                )
                                .addQuery(selected);
                            ref
                                .read(
                                  openFoodFactsSearchQueryProvider.notifier,
                                )
                                .state = selected;
                          },
                        ),
                        const SizedBox(height: AppSpacing.lg),
                        Center(
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.md),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AppIcon(
                                  AppIcons.barcode,
                                  size: AppIconSize.hero,
                                  color: theme.colorScheme.onSurfaceVariant
                                      .withValues(alpha: 0.4),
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
                        ),
                      ],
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
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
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
                                    child: const AppIcon(
                                      AppIcons.pantry,
                                      size: AppIconSize.nav,
                                    ),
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
                            trailing: const AppIcon(
                              AppIcons.forward,
                              size: AppIconSize.inline,
                            ),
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
