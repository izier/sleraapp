import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';

class PriceContributionSheet extends ConsumerStatefulWidget {
  const PriceContributionSheet({
    super.key,
    required this.ingredientName,
    required this.defaultUnit,
  });

  final String ingredientName;
  final String defaultUnit;

  static Future<void> show(BuildContext context, String name, String unit) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show(
      context: context,
      title: t.priceContributionTitle,
      useNavbarPadding: true,
      child: PriceContributionSheet(ingredientName: name, defaultUnit: unit),
    );
  }

  @override
  ConsumerState<PriceContributionSheet> createState() =>
      _PriceContributionSheetState();
}

class _PriceContributionSheetState
    extends ConsumerState<PriceContributionSheet> {
  final _priceController = TextEditingController();
  final _storeController = TextEditingController();
  bool _isSubmitting = false;
  String _storeType = 'unknown';

  @override
  void dispose() {
    _priceController.dispose();
    _storeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context)!;
    final personalization = ref.watch(personalizationProvider).asData?.value;
    final currency = personalization?.currency ?? 'IDR';

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Text(
            t.priceContributionHelp(widget.ingredientName),
            style: AppTypography.subheadline.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: Row(
            children: [
              Expanded(
                flex: 2,
                child: TextField(
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  autofocus: true,
                  decoration: InputDecoration(
                    labelText: t.priceContributionPriceLabel(currency),
                    hintText: t.priceContributionPriceHint,
                    prefixText: currency == 'IDR'
                        ? 'Rp '
                        : (currency == 'USD' ? '\$ ' : '$currency '),
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(AppSpacing.md),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                  child: Center(
                    child: Text(
                      t.priceContributionUnitLabel(widget.defaultUnit),
                      style: AppTypography.labelMedium.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: TextField(
            controller: _storeController,
            decoration: InputDecoration(
              labelText: t.priceContributionStoreLabel,
              hintText: t.priceContributionStoreHint,
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
          child: DropdownButtonFormField<String>(
            initialValue: _storeType,
            decoration: InputDecoration(
              labelText: t.priceContributionStoreTypeLabel,
            ),
            items: [
              DropdownMenuItem(
                value: 'unknown',
                child: Text(t.priceContributionStoreTypeUnknown),
              ),
              DropdownMenuItem(
                value: 'traditional_market',
                child: Text(t.priceContributionStoreTypeTraditionalMarket),
              ),
              DropdownMenuItem(
                value: 'supermarket',
                child: Text(t.priceContributionStoreTypeSupermarket),
              ),
              DropdownMenuItem(
                value: 'specialty',
                child: Text(t.priceContributionStoreTypeSpecialty),
              ),
              DropdownMenuItem(
                value: 'online',
                child: Text(t.priceContributionStoreTypeOnline),
              ),
              DropdownMenuItem(
                value: 'wholesale',
                child: Text(t.priceContributionStoreTypeWholesale),
              ),
            ],
            onChanged: (value) {
              if (value == null) return;
              setState(() => _storeType = value);
            },
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        Padding(
          padding: const EdgeInsets.all(AppSpacing.md),
          child: FilledButton.icon(
            onPressed: _isSubmitting ? null : _submit,
            icon: _isSubmitting
                ? const AppleSmallLoadingIndicator()
                : const Icon(CupertinoIcons.sparkles),
            label: Text(t.priceContributionSubmit),
          ),
        ),
        const SizedBox(height: AppSpacing.huge),
      ],
    );
  }

  Future<void> _submit() async {
    final price = double.tryParse(_priceController.text.replaceAll(',', '.'));
    if (price == null || price <= 0) return;
    final t = AppLocalizations.of(context)!;

    setState(() => _isSubmitting = true);

    try {
      final user = ref.read(authStateProvider).value;
      final personalization = ref.read(personalizationProvider).asData?.value;
      if (user == null || personalization == null) return;

      final ingredientId = PantryIngredientIds.localFromDisplayName(
        widget.ingredientName,
      );

      await FirebaseFirestore.instance
          .collection('ingredient_price_contributions')
          .add({
            'ingredientId': ingredientId,
            'ingredient': widget.ingredientName,
            'region': personalization.region.isEmpty
                ? 'Indonesia'
                : personalization.region,
            'city': personalization.city,
            'price': price,
            'unit': widget.defaultUnit,
            'currency': personalization.currency.isEmpty
                ? 'IDR'
                : personalization.currency,
            'storeName': _storeController.text.trim(),
            'storeType': _storeType,
            'userId': user.id,
            'createdAt': FieldValue.serverTimestamp(),
          });

      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.priceContributionThanksPending)),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.priceContributionError(e.toString()))),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}
