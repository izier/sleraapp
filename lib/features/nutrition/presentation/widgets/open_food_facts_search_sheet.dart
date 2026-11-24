import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/providers/app_settings_provider.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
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
      if (!mounted) return;
      ref.read(openFoodFactsSearchQueryProvider.notifier).state = query;
    });
  }

  Future<void> _scanBarcode(BuildContext context) async {
    final t = AppLocalizations.of(context)!;
    final barcode = await Navigator.of(context).push<String>(
      MaterialPageRoute<String>(
        builder: (context) => const BarcodeScannerView(),
      ),
    );
    if (barcode == null || barcode.trim().isEmpty || !mounted) return;
    final service = ref.read(nutritionOpenFoodFactsServiceProvider);
    final languageCode = ref.read(localeProvider).languageCode;
    try {
      final product = await service.lookupBarcode(
        barcode.trim(),
        languageCode: languageCode,
      );
      if (!mounted) return;
      if (product != null) {
        await ScannedProductModal.show(this.context, product);
      } else {
        SleraToast.warning(this.context, t.productNotFoundTryManual);
      }
    } catch (_) {
      if (mounted) {
        SleraToast.error(this.context, t.errorSomethingWentWrong);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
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
                        AppEmptyState.initial(
                          iconPair: AppIcons.barcode,
                          title: t.scanBarcode,
                          message: t.scanBarcodePrompt,
                        ),
                      ],
                    ),
                  )
                : searchResultsAsync.when(
                    data: (products) {
                      if (products.isEmpty) {
                        return Center(
                          child: AppEmptyState.searchEmpty(
                            query: query,
                            message: t.productNotFoundTryManual,
                          ),
                        );
                      }

                      return ListView.separated(
                        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                        itemCount: products.length,
                        separatorBuilder: (_, _) =>
                            Divider(height: 1, color: ext.dividerColor),
                        itemBuilder: (context, index) {
                          final product = products[index];

                          return ListTile(
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: AppSpacing.xs,
                            ),
                            leading: product.imageUrl != null
                                ? ClipRRect(
                                    borderRadius: AppRadius.smRadius,
                                    child: CachedNetworkImage(
                                      imageUrl: product.imageUrl!,
                                      width: 48,
                                      height: 48,
                                      fit: BoxFit.contain,
                                      memCacheWidth: 144,
                                    ),
                                  )
                                : Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: ext.surfaceAltColor,
                                      borderRadius: AppRadius.smRadius,
                                    ),
                                    child: Center(
                                      child: AppIcon(
                                        AppIcons.pantry,
                                        size: AppIconSize.nav,
                                        color: ext.textSecondary,
                                      ),
                                    ),
                                  ),
                            title: Text(
                              product.name,
                              style: AppTypography.bodyEmphasized.copyWith(
                                color: ext.textPrimary,
                              ),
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
                                        color: ext.primaryText,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                if (product.nutriScore != null)
                                  NutriScoreBadge(
                                    grade: product.nutriScore!,
                                    size: NutriScoreSize.small,
                                  ),
                              ],
                            ),
                            trailing: AppIcon(
                              AppIcons.forward,
                              size: AppIconSize.inline,
                              color: ext.textTertiary,
                            ),
                            onTap: () => ScannedProductModal.show(context, product),
                          );
                        },
                      );
                    },
                    loading: () => const Center(child: AppleLoadingIndicator()),
                    error: (err, _) => Center(
                      child: AppEmptyState.error(
                        title: t.errorSomethingWentWrong,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
