import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/inputs/app_dropdown.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_section_header.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../providers/video_post_provider.dart';
import '../widgets/recipe_picker_sheet.dart';

class BitesUploadPage extends ConsumerStatefulWidget {
  const BitesUploadPage({super.key, this.initialVideoPath});
  final String? initialVideoPath;

  @override
  ConsumerState<BitesUploadPage> createState() => _BitesUploadPageState();
}

class _BitesUploadPageState extends ConsumerState<BitesUploadPage> {
  final _titleController = TextEditingController();
  final _captionController = TextEditingController();
  final _picker = ImagePicker();

  String? _videoPath;
  Recipe? _selectedRecipe;
  String _selectedCategory = 'cooking_hacks';
  bool _isUploading = false;
  String? _errorMessage;

  static const List<String> _categoryKeys = [
    'cooking_hacks',
    'quick_meals',
    'urban_garden',
    'hardware_review',
    'baking',
    'street_food',
    'other',
  ];

  String _getCategoryLabel(AppLocalizations t, String value) {
    switch (value) {
      case 'cooking_hacks':
        return t.categoryCookingHacks;
      case 'quick_meals':
        return t.categoryQuickMeals;
      case 'urban_garden':
        return t.categoryUrbanGarden;
      case 'hardware_review':
        return t.categoryHardwareReview;
      case 'baking':
        return t.categoryBakingPastry;
      case 'street_food':
        return t.categoryStreetFood;
      case 'other':
      default:
        return t.categoryOther;
    }
  }

  @override
  void initState() {
    super.initState();
    _videoPath = widget.initialVideoPath;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _captionController.dispose();
    super.dispose();
  }

  Future<void> _pickVideo(ImageSource source) async {
    try {
      final file = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 3),
      );
      if (file != null) {
        setState(() {
          _videoPath = file.path;
          _errorMessage = null;
        });
      }
    } catch (e) {
      setState(() => _errorMessage = 'Failed to select video: $e');
    }
  }

  Future<void> _showVideoSourceDialog() async {
    final source = await AppBottomSheet.showImageSourcePicker(
      context,
      title: AppLocalizations.of(context)!.addVideoToBite,
      includeVideo: true,
    );
    if (source != null && mounted) {
      _pickVideo(source);
    }
  }

  Future<void> _selectRecipe() async {
    final picked = await RecipePickerSheet.show(
      context,
      selectedRecipeId: _selectedRecipe?.id,
    );
    if (picked != null) {
      setState(() => _selectedRecipe = picked);
    }
  }

  Future<void> _handleSubmit() async {
    if (!FeatureGate.checkOrPrompt(context, ref, AppFeature.bitesUpload)) {
      return;
    }
    final t = AppLocalizations.of(context)!;
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      setState(() => _errorMessage = t.notSignedIn);
      return;
    }

    if (_videoPath == null || _videoPath!.trim().isEmpty) {
      setState(() => _errorMessage = t.selectVideoFileRequired);
      return;
    }

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _errorMessage = t.enterBiteTitleRequired);
      return;
    }

    if (_selectedRecipe == null) {
      setState(() => _errorMessage = t.attachRecipeRequired);
      return;
    }

    setState(() {
      _isUploading = true;
      _errorMessage = null;
    });
    HapticFeedback.mediumImpact();

    try {
      await ref.read(uploadVideoPostProvider)(
        userId: user.id,
        creatorName: user.displayName.isNotEmpty
            ? user.displayName
            : user.username,
        creatorAvatar: user.avatarUrl ?? '',
        title: title,
        filePath: _videoPath!,
        caption: _captionController.text.trim(),
        category: _selectedCategory,
        recipeId: _selectedRecipe!.id,
        recipeTitle: _selectedRecipe!.title,
        customThumbnailUrl: _selectedRecipe!.mainImageUrl,
      );

      if (mounted) {
        HapticFeedback.heavyImpact();
        SleraToast.success(context, t.bitePublishedSuccess);
        context.pop();
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isUploading = false;
          _errorMessage = e.toString();
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final uploadStatus = ref.watch(
      featureAccessStatusProvider(AppFeature.bitesUpload),
    );
    if (uploadStatus.isGloballyDisabled) {
      return Scaffold(
        body: NestedScrollView(
          headerSliverBuilder: (context, _) => [
            SliverAppBar.large(
              backgroundColor: ext.bgColor,
              surfaceTintColor: AppColors.transparent,
              scrolledUnderElevation: 0,
              title: Text(t.createBiteTitle),
              leadingWidth: SleraBackButton.appBarLeadingWidth,
              leading: const SleraBackButton(),
            ),
          ],
          body: const FeatureDisabledView(feature: AppFeature.bitesUpload),
        ),
      );
    }

    final width = MediaQuery.sizeOf(context).width;
    final isBounded = SleraBreakpoints.classifyWidth(width).isMediumUp;

    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar.large(
            backgroundColor: ext.bgColor,
            surfaceTintColor: AppColors.transparent,
            scrolledUnderElevation: 0,
            title: Text(t.createBiteTitle),
            leading: const SleraBackButton(),
          ),
        ],
        body: SafeArea(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: EdgeInsets.symmetric(
              horizontal: SleraBreakpoints.contentSidePaddingForWidth(
                width,
                compactPadding: AppSpacing.screenPadding,
              ),
              vertical: AppSpacing.md,
            ),
            child: AdaptiveContentWidth(
              maxWidth: isBounded ? 600 : double.infinity,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Error banner
                  if (_errorMessage != null) ...[
                    SleraCard.outlined(
                      color: ext.errorBg,
                      borderColor: ext.errorText.withValues(alpha: 0.35),
                      padding: const EdgeInsets.all(AppSpacing.md),
                      child: Row(
                        children: [
                          AppIcon(
                            AppIcons.warning,
                            selected: true,
                            color: ext.errorText,
                            size: AppIconSize.control,
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: AppTypography.caption1Emphasized.copyWith(
                                color: ext.errorText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],

                  // Video Selector / Preview Card
                  _buildVideoSection(ext),
                  const SizedBox(height: AppSpacing.lg),

                  // Title Input
                  Text(
                    t.biteTitle,
                    style: AppTypography.headline.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppTextField(
                    controller: _titleController,
                    maxLength: 100,
                    hintText: t.biteTitleHint,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Caption / Description Input
                  Text(
                    t.captionAndKitchenTips,
                    style: AppTypography.headline.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppTextField(
                    controller: _captionController,
                    maxLines: 3,
                    maxLength: 500,
                    hintText: t.captionKitchenTipsHint,
                  ),
                  const SizedBox(height: AppSpacing.md),

                  // Category Selector
                  Text(
                    t.biteCategory,
                    style: AppTypography.headline.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  AppDropdown<String>(
                    value: _selectedCategory,
                    items: _categoryKeys.map((catKey) {
                      return DropdownMenuItem<String>(
                        value: catKey,
                        child: Text(_getCategoryLabel(t, catKey)),
                      );
                    }).toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setState(() => _selectedCategory = val);
                      }
                    },
                  ),
                  const SizedBox(height: AppSpacing.lg),

                  // Recipe Link Section (Slera Core Requirement)
                  _buildRecipeSection(ext),
                  const SizedBox(height: AppSpacing.xxl),

                  // Submit Button
                  SleraButton.filled(
                    width: double.infinity,
                    isLoading: _isUploading,
                    label: _isUploading ? t.publishingBite : t.publishBite,
                    onPressed: _isUploading ? null : _handleSubmit,
                  ),
                  const SizedBox(height: AppSpacing.huge),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoSection(AppThemeExtension ext) {
    final t = AppLocalizations.of(context)!;
    if (_videoPath == null) {
      return SleraCard.outlined(
        onTap: _showVideoSourceDialog,
        height: 180,
        color: ext.surfaceAltColor,
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: ext.tonalBg,
                shape: BoxShape.circle,
              ),
              child: AppIcon(
                AppIcons.video,
                selected: true,
                size: AppIconSize.feature,
                color: ext.primaryText,
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              t.uploadVideo,
              style: AppTypography.headline.copyWith(color: ext.textPrimary),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              t.uploadVideoSubtitle,
              style: AppTypography.caption1.copyWith(color: ext.textSecondary),
            ),
          ],
        ),
      );
    }

    final file = File(_videoPath!);
    final fileName = file.path.split(Platform.pathSeparator).last;

    return SleraCard.tonal(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: ext.cardColor,
              borderRadius: AppRadius.smRadius,
            ),
            child: Center(
              child: AppIcon(
                AppIcons.play,
                selected: true,
                size: AppIconSize.feature,
                color: ext.primaryText,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.videoSelected,
                  style: AppTypography.subheadlineEmphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
                const SizedBox(height: AppSpacing.xxs),
                Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption1.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          SleraIconButton.ghost(
            tooltip: t.changeVideo,
            appIcon: AppIcons.refresh,
            onPressed: _showVideoSourceDialog,
          ),
          const SizedBox(width: AppSpacing.xs),
          SleraIconButton.ghost(
            tooltip: t.removeAction,
            appIcon: AppIcons.delete,
            iconColor: ext.errorText,
            onPressed: () => setState(() => _videoPath = null),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeSection(AppThemeExtension ext) {
    final t = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SleraSectionHeader(
          title: t.attachedRecipe,
          actionLabel: _selectedRecipe != null ? t.changeAction : null,
          onAction: _selectedRecipe != null ? _selectRecipe : null,
          dense: true,
        ),
        const SizedBox(height: AppSpacing.xs),
        if (_selectedRecipe == null)
          SleraCard.outlined(
            onTap: _selectRecipe,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                AppIcon(
                  AppIcons.recipes,
                  color: ext.primaryText,
                  size: AppIconSize.nav,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        t.linkStructuredRecipe,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                      Text(
                        t.linkRecipeExplanation,
                        style: AppTypography.caption1.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                AppIcon(
                  AppIcons.forward,
                  size: AppIconSize.inline,
                  color: ext.textTertiary,
                ),
              ],
            ),
          )
        else
          SleraCard.tonal(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Row(
              children: [
                RecipeImage(
                  url: _selectedRecipe!.mainImageUrl,
                  width: 50,
                  height: 50,
                  borderRadius: AppRadius.smRadius,
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _selectedRecipe!.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.subheadlineEmphasized.copyWith(
                          color: ext.textPrimary,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        '${_selectedRecipe!.servings} servings • ${_selectedRecipe!.ingredients.length} ingredients',
                        style: AppTypography.caption1.copyWith(
                          color: ext.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                SleraIconButton.ghost(
                  appIcon: AppIcons.close,
                  size: SleraIconButtonSize.small,
                  iconColor: ext.errorText,
                  onPressed: () => setState(() => _selectedRecipe = null),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
