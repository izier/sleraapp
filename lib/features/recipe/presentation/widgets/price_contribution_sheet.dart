import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/audio/sound_service.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/badges/slera_badge.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/app_dropdown.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../pantry/domain/services/pantry_ingredient.dart';
import '../../../shopping/presentation/providers/market_trends_provider.dart';
import '../../../../shared/utils/unit_converter.dart';

final Map<String, NumberFormat> _priceContributionCurrencyFormatCache = {};

class PriceContributionSheet extends ConsumerStatefulWidget {
  const PriceContributionSheet({
    super.key,
    required this.ingredientName,
    required this.defaultUnit,
  });

  final String ingredientName;
  final String defaultUnit;

  static Future<void> show(BuildContext context, String name, String unit) {
    if (!requireSignedInContext(context)) return Future.value();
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
  late String _selectedUnit;

  static const _contributionUnits = [
    'kg',
    '100g',
    'l',
    'pack',
    'pcs',
    'buah',
    'butir',
    'ikat',
    'bottle',
    'can',
  ];

  static String _normalizeContributionUnit(String raw) {
    final u = raw.trim().toLowerCase();
    if (u.isEmpty ||
        u == 'g' ||
        u == 'gr' ||
        u == 'grm' ||
        u == 'gram' ||
        u == 'grams' ||
        u == 'mg' ||
        u == 'ons' ||
        u == 'kg' ||
        u == 'kilogram') {
      return 'kg';
    }
    if (u == 'ml' || u == 'cc' || u == 'l' || u == 'liter' || u == 'liters') {
      return 'l';
    }
    if (u == 'bh' || u == 'buah') return 'buah';
    if (u == 'btr' || u == 'butir') return 'butir';
    if (u == 'bks' || u == 'bungkus' || u == 'pack') return 'pack';
    if (_contributionUnits.contains(u)) return u;
    return 'pcs';
  }

  static ({double quantity, String unit}) _contributionUnitSpec(String unit) {
    if (unit == '100g') return (quantity: 100.0, unit: 'g');
    return (quantity: 1.0, unit: unit);
  }

  @override
  void initState() {
    super.initState();
    _selectedUnit = _normalizeContributionUnit(widget.defaultUnit);
    _priceController.addListener(_onPriceChanged);
  }

  void _onPriceChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _priceController.removeListener(_onPriceChanged);
    _priceController.dispose();
    _storeController.dispose();
    super.dispose();
  }

  String _formatCurrency(double amount, String currency) {
    if (amount <= 0) return 'Rp 0';
    final symbol = currency == 'IDR'
        ? 'Rp '
        : (currency == 'USD' ? '\$ ' : '$currency ');
    final decimalDigits = amount % 1 == 0 ? 0 : 2;
    final locale = currency == 'IDR' ? 'id_ID' : 'en_US';
    final cacheKey = '$locale|$symbol|$decimalDigits';
    return _priceContributionCurrencyFormatCache
        .putIfAbsent(
          cacheKey,
          () => NumberFormat.currency(
            symbol: symbol,
            decimalDigits: decimalDigits,
            locale: locale,
          ),
        )
        .format(amount);
  }

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;
    final personalization = ref.watch(personalizationProvider).asData?.value;
    final rawCurrency = personalization?.currency.trim() ?? '';
    final currency = rawCurrency.isNotEmpty ? rawCurrency : 'IDR';

    final enteredPrice = double.tryParse(_priceController.text.replaceAll(',', '.'));
    final ingredientId = PantryIngredientIds.localFromDisplayName(widget.ingredientName);
    final allIndices = ref.watch(allRegionalPriceIndicesProvider).asData?.value ?? const [];
    final existingIndex = allIndices.where((i) {
      final id = i.ingredientId.toLowerCase();
      final target = ingredientId.toLowerCase();
      final name = i.ingredient.toLowerCase();
      final targetName = widget.ingredientName.toLowerCase();
      return id == target || id.contains(target) || name == targetName || name.contains(targetName);
    }).firstOrNull;

    final baselinePrice = existingIndex?.averagePrice;
    final hasBaseline = baselinePrice != null && baselinePrice > 0;
    final hasEnteredPrice = enteredPrice != null && enteredPrice > 0;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.priceContributionHelp(widget.ingredientName),
          style: AppTypography.subheadline.copyWith(color: ext.textSecondary),
        ),
        const SizedBox(height: AppSpacing.lg),
        Row(
          children: [
            Expanded(
              flex: 2,
              child: AppTextField(
                controller: _priceController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                autofocus: true,
                labelText: t.priceContributionPriceLabel(currency),
                hintText: currency == 'IDR'
                    ? (Localizations.localeOf(context).languageCode.startsWith('id')
                        ? 'mis. 38000'
                        : 'e.g. 38000')
                    : (Localizations.localeOf(context).languageCode.startsWith('id')
                        ? 'mis. 4.50'
                        : 'e.g. 4.50'),
                prefixText: currency == 'IDR'
                    ? 'Rp '
                    : (currency == 'USD' ? '\$ ' : '$currency '),
              ),
            ),
            const SizedBox(width: AppSpacing.md),
            Expanded(
              child: AppDropdown<String>(
                value: _selectedUnit,
                labelText: t.unit,
                items: _contributionUnits
                    .map(
                      (u) => DropdownMenuItem(
                        value: u,
                        child: Text(t.priceContributionUnitLabel(u)),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setState(() => _selectedUnit = value);
                },
              ),
            ),
          ],
        ),

        // Live Real-Time Price Change Calculation Banner
        if (hasBaseline && hasEnteredPrice) ...[
          const SizedBox(height: AppSpacing.md),
          Builder(
            builder: (context) {
              final delta = enteredPrice - baselinePrice;
              final deltaPercent = double.parse(
                ((delta / baselinePrice) * 100).toStringAsFixed(1),
              );
              final isRising = deltaPercent > 1.0;
              final isFalling = deltaPercent < -1.0;
              final trendTextColor = isRising
                  ? ext.errorText
                  : (isFalling ? ext.successText : ext.textSecondary);
              final trendBgColor = isRising
                  ? ext.errorBg
                  : (isFalling ? ext.successBg : ext.surfaceAltColor);
              final trendIcon = isRising
                  ? AppIcons.arrowUp
                  : (isFalling ? AppIcons.arrowDown : AppIcons.remove);
              final trendTone = isRising
                  ? SleraBadgeTone.error
                  : (isFalling
                        ? SleraBadgeTone.success
                        : SleraBadgeTone.neutral);
              final deltaSign = isRising ? '+' : '';

              return SleraCard.outlined(
                padding: const EdgeInsets.all(AppSpacing.md),
                color: trendBgColor,
                borderColor: trendTextColor.withValues(alpha: 0.3),
                borderRadius: AppRadius.md,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              AppIcon(
                                trendIcon,
                                size: AppIconSize.inline,
                                color: trendTextColor,
                              ),
                              const SizedBox(width: AppSpacing.xs6),
                              Flexible(
                                child: Text(
                                  t.priceChangePercent('$deltaSign$deltaPercent'),
                                  style: AppTypography.caption1Emphasized
                                      .tabularFigures()
                                      .copyWith(color: trendTextColor),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        SleraBadge(
                          label: isRising
                              ? t.trendRising
                              : (isFalling ? t.trendFalling : t.trendStable),
                          tone: trendTone,
                          compact: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      t.priceComparisonLabel(
                        _formatCurrency(baselinePrice, currency),
                        _formatCurrency(enteredPrice, currency),
                        widget.defaultUnit,
                      ),
                      style: AppTypography.caption2.copyWith(
                        color: ext.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],

        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _storeController,
          labelText: t.priceContributionStoreLabel,
          hintText: t.priceContributionStoreHint,
        ),
        const SizedBox(height: AppSpacing.md),
        AppDropdown<String>(
          value: _storeType,
          labelText: t.priceContributionStoreTypeLabel,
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
        const SizedBox(height: AppSpacing.xl),
        SleraButton.filled(
          onPressed: _isSubmitting ? null : _submit,
          isLoading: _isSubmitting,
          icon: const AppIcon(AppIcons.aiSparkles, size: AppIconSize.inline),
          label: t.priceContributionSubmit,
          width: double.infinity,
        ),
      ],
    );
  }

  Future<void> _submit() async {
    final t = AppLocalizations.of(context)!;
    final price = double.tryParse(_priceController.text.replaceAll(',', '.'));
    if (price == null || price <= 0) {
      SleraToast.warning(context, t.errorInvalidQuantity);
      return;
    }
    if (!requireSignedInUser(context, ref, popCurrentSheet: true)) return;
    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    setState(() => _isSubmitting = true);

    try {
      final personalization =
          ref.read(personalizationProvider).asData?.value ??
          UserPersonalization.empty(userId: user.id);

      final ingredientId = PantryIngredientIds.localFromDisplayName(
        widget.ingredientName,
      );
      final unitSpec = _contributionUnitSpec(_selectedUnit);
      final qty = unitSpec.quantity;
      final rawUnit = unitSpec.unit;
      final normalized = UnitConverter.normalize(qty, rawUnit);
      final baseUnitPrice = normalized.quantity > 0
          ? price / normalized.quantity
          : price;
      final unitFam = UnitConverter.unitFamily(rawUnit) ?? 'count';

      // 1. Write securely to Firestore with user UID and bounded payload first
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
            'quantity': qty,
            'unit': rawUnit,
            'unitPrice': price,
            'baseUnit': normalized.unit,
            'baseQuantity': normalized.quantity,
            'baseUnitPrice': baseUnitPrice,
            'unitFamily': unitFam,
            'currency': personalization.currency.isEmpty
                ? 'IDR'
                : personalization.currency,
            'storeName': _storeController.text.trim(),
            'storeType': _storeType,
            'userId': user.id,
            'createdAt': FieldValue.serverTimestamp(),
          });

      // 2. Record locally and play tactile feedback only after Firestore write succeeds
      final observation = UserPriceObservation(
        ingredientId: ingredientId,
        price: price,
        unit: rawUnit,
        timestamp: DateTime.now(),
        storeName: _storeController.text.trim().isNotEmpty
            ? _storeController.text.trim()
            : null,
        storeType: _storeType,
      );
      ref
          .read(localPriceObservationsProvider.notifier)
          .recordObservation(observation);
      ref.read(soundServiceProvider).play(
        SleraSound.actionPop,
        haptic: SleraHaptic.light,
      );

      if (mounted) {
        Navigator.pop(context);
        SleraToast.success(context, t.priceContributionThanksPending);
      }
    } catch (e) {
      if (mounted) {
        SleraToast.error(context, t.priceContributionError(e.toString()));
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}

