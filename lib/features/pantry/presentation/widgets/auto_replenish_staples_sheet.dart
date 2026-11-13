import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/auto_replenish_rule.dart';
import '../../domain/services/pantry_ingredient.dart';
import '../providers/auto_replenish_provider.dart';
import '../providers/pantry_providers.dart';
import '../../../../l10n/app_localizations.dart';

class AutoReplenishStaplesSheet extends ConsumerStatefulWidget {
  const AutoReplenishStaplesSheet({super.key});

  static Future<void> show(BuildContext context) async {
    if (!FeatureGate.checkContextOrPrompt(context, AppFeature.autoReplenish)) {
      return;
    }
    final t = AppLocalizations.of(context);
    return AppBottomSheet.show<void>(
      context: context,
      title: t?.autoReplenishingStaplesTitle ?? 'Auto-Replenishing Staples',
      child: const AutoReplenishStaplesSheet(),
    );
  }

  @override
  ConsumerState<AutoReplenishStaplesSheet> createState() =>
      _AutoReplenishStaplesSheetState();
}

class _AutoReplenishStaplesSheetState
    extends ConsumerState<AutoReplenishStaplesSheet> {
  bool _isCreatingCustom = false;
  final _nameController = TextEditingController();
  double _minThreshold = 2.0;
  double _restockAmount = 6.0;
  String _unit = 'pcs';
  AutoReplenishTriggerType _triggerType = AutoReplenishTriggerType.threshold;
  int _scheduledWeekday = 7; // Sunday

  static const _unitOptions = [
    'pcs',
    'kg',
    'g',
    'l',
    'ml',
    'bottle',
    'pack',
    'can',
    'box',
    'butir',
    'siung',
    'ikat',
    'bungkus',
  ];

  static const _starterPresets = [
    (
      id: 'eggs',
      nameEn: 'Fresh Eggs',
      nameId: 'Telur Ayam',
      min: 3.0,
      restock: 10.0,
      unit: 'butir',
      emoji: '🥚',
    ),
    (
      id: 'milk',
      nameEn: 'Fresh Milk',
      nameId: 'Susu Cair',
      min: 0.5,
      restock: 1.0,
      unit: 'l',
      emoji: '🥛',
    ),
    (
      id: 'cooking_oil',
      nameEn: 'Cooking Oil',
      nameId: 'Minyak Goreng',
      min: 0.5,
      restock: 2.0,
      unit: 'l',
      emoji: '🛢️',
    ),
    (
      id: 'rice',
      nameEn: 'White Rice',
      nameId: 'Beras Putih',
      min: 1.0,
      restock: 5.0,
      unit: 'kg',
      emoji: '🍚',
    ),
    (
      id: 'garlic',
      nameEn: 'Garlic',
      nameId: 'Bawang Putih',
      min: 3.0,
      restock: 10.0,
      unit: 'siung',
      emoji: '🧄',
    ),
    (
      id: 'onions',
      nameEn: 'Shallots / Onions',
      nameId: 'Bawang Merah',
      min: 4.0,
      restock: 15.0,
      unit: 'butir',
      emoji: '🧅',
    ),
    (
      id: 'butter',
      nameEn: 'Butter',
      nameId: 'Mentega / Butter',
      min: 50.0,
      restock: 200.0,
      unit: 'g',
      emoji: '🧈',
    ),
    (
      id: 'bread',
      nameEn: 'White Bread',
      nameId: 'Roti Tawar',
      min: 2.0,
      restock: 1.0,
      unit: 'pack',
      emoji: '🍞',
    ),
  ];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _addPresetRule(
    String ingredientId,
    String displayName,
    double minThreshold,
    double restockQuantity,
    String unit,
  ) async {
    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    final householdId = await resolvePantryHouseholdId(user);
    final now = DateTime.now();

    final rule = AutoReplenishRule(
      id: '',
      householdId: householdId,
      ingredientId: ingredientId,
      displayName: displayName,
      minThresholdQuantity: minThreshold,
      restockQuantity: restockQuantity,
      quantityUnit: unit,
      triggerType: AutoReplenishTriggerType.both,
      scheduledWeekday: 7,
      createdAt: now,
      updatedAt: now,
    );

    await ref.read(autoReplenishControllerProvider.notifier).saveRule(rule);
  }

  Future<void> _saveCustomRule() async {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;
    final householdId = await resolvePantryHouseholdId(user);
    final now = DateTime.now();

    final slug = PantryIngredientIds.localFromDisplayName(name);

    final rule = AutoReplenishRule(
      id: '',
      householdId: householdId,
      ingredientId: slug,
      displayName: name,
      minThresholdQuantity: _minThreshold,
      restockQuantity: _restockAmount,
      quantityUnit: _unit,
      triggerType: _triggerType,
      scheduledWeekday: _scheduledWeekday,
      createdAt: now,
      updatedAt: now,
    );

    await ref.read(autoReplenishControllerProvider.notifier).saveRule(rule);
    setState(() {
      _isCreatingCustom = false;
      _nameController.clear();
      _minThreshold = 2.0;
      _restockAmount = 6.0;
    });
  }

  String _weekdayName(int weekday, bool isIndonesian) {
    if (isIndonesian) {
      return switch (weekday) {
        1 => 'Senin',
        2 => 'Selasa',
        3 => 'Rabu',
        4 => 'Kamis',
        5 => 'Jumat',
        6 => 'Sabtu',
        _ => 'Minggu',
      };
    }
    return switch (weekday) {
      1 => 'Monday',
      2 => 'Tuesday',
      3 => 'Wednesday',
      4 => 'Thursday',
      5 => 'Friday',
      6 => 'Saturday',
      _ => 'Sunday',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final t = AppLocalizations.of(context);
    final locale = Localizations.localeOf(context);
    final isIndonesian = locale.languageCode.toLowerCase().startsWith('id');

    final rulesAsync = ref.watch(autoReplenishRulesProvider);
    final rules = rulesAsync.value ?? [];

    final activeSlugs = rules.map((r) => r.ingredientId.toLowerCase()).toSet();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
            Text(
              isIndonesian
                  ? 'Otomatis masukkan barang pokok ke daftar belanja saat stok dapur menipis atau setiap jadwal mingguan.'
                  : 'Automatically queue staple items into your household shopping list when pantry stock runs low or on a weekly schedule.',
              style: AppTypography.footnote.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: AppSpacing.md),

            // Starter Presets Carousel
            Text(
              isIndonesian ? 'Barang Pokok Populer (1-Sentuh)' : 'Quick Staple Presets (1-Tap)',
              style: AppTypography.subheadlineEmphasized,
            ),
            const SizedBox(height: AppSpacing.xs),
            SizedBox(
              height: 40,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                clipBehavior: Clip.none,
                padding: const EdgeInsets.only(right: AppSpacing.sm),
                itemCount: _starterPresets.length,
                separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.xs),
                itemBuilder: (context, index) {
                  final p = _starterPresets[index];
                  final isAlreadyAdded = activeSlugs.contains(p.id);
                  final labelName = isIndonesian ? p.nameId : p.nameEn;

                  return ActionChip(
                    avatar: Text(p.emoji, style: const TextStyle(fontSize: 13)),
                    label: Text(
                      isAlreadyAdded ? '$labelName ✓' : labelName,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: isAlreadyAdded ? FontWeight.bold : FontWeight.normal,
                        color: isAlreadyAdded ? AppColors.success : theme.colorScheme.onSurface,
                      ),
                    ),
                    backgroundColor: isAlreadyAdded
                        ? AppColors.success.withValues(alpha: 0.12)
                        : theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                    side: BorderSide(
                      color: isAlreadyAdded ? AppColors.success : theme.colorScheme.outlineVariant,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(AppRadius.pillRadius.topLeft.x),
                    ),
                    onPressed: isAlreadyAdded
                        ? null
                        : () => _addPresetRule(
                              p.id,
                              labelName,
                              p.min,
                              p.restock,
                              p.unit,
                            ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.lg),

            // Active Rules Header
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${isIndonesian ? "Aturan Aktif" : "Active Staple Rules"} (${rules.length})',
                  style: AppTypography.subheadlineEmphasized,
                ),
                TextButton.icon(
                  onPressed: () {
                    setState(() => _isCreatingCustom = !_isCreatingCustom);
                  },
                  icon: Icon(
                    _isCreatingCustom ? CupertinoIcons.minus_circle : CupertinoIcons.plus_circle,
                    size: 16,
                  ),
                  label: Text(_isCreatingCustom
                      ? (isIndonesian ? 'Batal' : 'Cancel')
                      : (isIndonesian ? 'Tambah Baru' : 'Add Custom')),
                ),
              ],
            ),

            if (_isCreatingCustom) ...[
              const SizedBox(height: AppSpacing.xs),
              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(color: theme.colorScheme.primary),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isIndonesian ? 'Tambah Aturan Pokok Baru' : 'Create Auto-Replenish Rule',
                      style: AppTypography.subheadlineEmphasized,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    AppTextField(
                      controller: _nameController,
                      labelText: isIndonesian ? 'Nama Bahan' : 'Ingredient Name',
                      hintText: isIndonesian ? 'mis. Kopi Bubuk, Gula Pasir' : 'e.g. Coffee Beans, Olive Oil',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t?.minThresholdLabel ??
                                    (isIndonesian
                                        ? 'Batas Minimum (≤)'
                                        : 'Min Threshold (≤)'),
                                style: AppTypography.caption1,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(CupertinoIcons.minus_circle, size: 20),
                                    onPressed: _minThreshold > 1
                                        ? () => setState(() => _minThreshold -= 1)
                                        : null,
                                  ),
                                  Text(
                                    _minThreshold == _minThreshold.toInt()
                                        ? '${_minThreshold.toInt()}'
                                        : '$_minThreshold',
                                    style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  IconButton(
                                    icon: const Icon(CupertinoIcons.plus_circle, size: 20),
                                    onPressed: () => setState(() => _minThreshold += 1),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t?.restockAmountLabel ??
                                    (isIndonesian
                                        ? 'Jumlah Restock (+)'
                                        : 'Restock Amount (+)'),
                                style: AppTypography.caption1,
                              ),
                              const SizedBox(height: 4),
                              Row(
                                children: [
                                  IconButton(
                                    icon: const Icon(CupertinoIcons.minus_circle, size: 20),
                                    onPressed: _restockAmount > 1
                                        ? () => setState(() => _restockAmount -= 1)
                                        : null,
                                  ),
                                  Text(
                                    _restockAmount == _restockAmount.toInt()
                                        ? '${_restockAmount.toInt()}'
                                        : '$_restockAmount',
                                    style: AppTypography.subheadline.copyWith(fontWeight: FontWeight.bold),
                                  ),
                                  IconButton(
                                    icon: const Icon(CupertinoIcons.plus_circle, size: 20),
                                    onPressed: () => setState(() => _restockAmount += 1),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        DropdownButton<String>(
                          value: _unit,
                          items: _unitOptions
                              .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                              .toList(),
                          onChanged: (val) {
                            if (val != null) setState(() => _unit = val);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    // Trigger Mode Segmented
                    CupertinoSlidingSegmentedControl<AutoReplenishTriggerType>(
                      groupValue: _triggerType,
                      children: {
                        AutoReplenishTriggerType.threshold: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: Text(
                            t?.triggerWhenLow ??
                                (isIndonesian ? 'Saat Menipis' : 'When Low'),
                            style: AppTypography.caption2,
                          ),
                        ),
                        AutoReplenishTriggerType.weeklySchedule: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: Text(
                            t?.triggerWeekly ??
                                (isIndonesian ? 'Jadwal Mingguan' : 'Weekly'),
                            style: AppTypography.caption2,
                          ),
                        ),
                        AutoReplenishTriggerType.both: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          child: Text(
                            t?.triggerBoth ??
                                (isIndonesian ? 'Keduanya' : 'Both'),
                            style: AppTypography.caption2,
                          ),
                        ),
                      },
                      onValueChanged: (val) {
                        if (val != null) setState(() => _triggerType = val);
                      },
                    ),
                    if (_triggerType != AutoReplenishTriggerType.threshold) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            isIndonesian ? 'Hari Restock:' : 'Restock Day:',
                            style: AppTypography.caption1,
                          ),
                          DropdownButton<int>(
                            value: _scheduledWeekday,
                            items: List.generate(7, (i) => i + 1)
                                .map((w) => DropdownMenuItem(
                                      value: w,
                                      child: Text(_weekdayName(w, isIndonesian)),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) setState(() => _scheduledWeekday = val);
                            },
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton(
                      onPressed: _saveCustomRule,
                      child: Text(isIndonesian ? 'Simpan Aturan' : 'Save Rule'),
                    ),
                  ],
                ),
              ),
            ],

            const SizedBox(height: AppSpacing.sm),
            rulesAsync.when(
              data: (items) {
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
                    child: Center(
                      child: Text(
                        isIndonesian
                            ? 'Belum ada aturan barang pokok. Pilih preset di atas atau tambah baru.'
                            : 'No auto-replenish staples set yet. Tap a quick preset above or create one!',
                        style: AppTypography.subheadline.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.xs),
                  itemBuilder: (context, index) {
                    final rule = items[index];

                    final triggerDescription = switch (rule.triggerType) {
                      AutoReplenishTriggerType.threshold =>
                        isIndonesian ? 'Saat stok ≤ ${rule.minThresholdQuantity} ${rule.quantityUnit}' : 'When stock ≤ ${rule.minThresholdQuantity} ${rule.quantityUnit}',
                      AutoReplenishTriggerType.weeklySchedule =>
                        isIndonesian ? 'Setiap ${_weekdayName(rule.scheduledWeekday, true)}' : 'Every ${_weekdayName(rule.scheduledWeekday, false)}',
                      AutoReplenishTriggerType.both =>
                        isIndonesian ? 'Saat ≤ ${rule.minThresholdQuantity} ${rule.quantityUnit} atau tiap ${_weekdayName(rule.scheduledWeekday, true)}' : 'When ≤ ${rule.minThresholdQuantity} ${rule.quantityUnit} or every ${_weekdayName(rule.scheduledWeekday, false)}',
                    };

                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(
                          color: rule.isEnabled
                              ? theme.colorScheme.outlineVariant
                              : theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      rule.displayName,
                                      style: AppTypography.subheadlineEmphasized.copyWith(
                                        color: rule.isEnabled ? null : theme.colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 1,
                                      ),
                                      decoration: BoxDecoration(
                                        color: AppColors.primary.withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: Text(
                                        '+${rule.restockQuantity == rule.restockQuantity.toInt() ? rule.restockQuantity.toInt() : rule.restockQuantity} ${rule.quantityUnit}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.primary,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  triggerDescription,
                                  style: AppTypography.caption1.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Switch.adaptive(
                            value: rule.isEnabled,
                            activeTrackColor: AppColors.primary,
                            onChanged: (val) {
                              ref
                                  .read(autoReplenishControllerProvider.notifier)
                                  .toggleRule(rule, val);
                            },
                          ),
                          IconButton(
                            icon: const Icon(CupertinoIcons.trash, size: 16),
                            color: theme.colorScheme.error,
                            onPressed: () {
                              ref
                                  .read(autoReplenishControllerProvider.notifier)
                                  .deleteRule(rule.id);
                            },
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: AppleLoadingIndicator()),
              error: (_, _) => const SizedBox.shrink(),
            ),
          ],
        );
  }
}
