import 'dart:io';
import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/feature_flags/app_features.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/feature_flags/feature_flag_service.dart';
import '../../../../shared/widgets/buttons/adaptive_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/gates/feature_gate.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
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
    final uploadStatus = ref.watch(
      featureAccessStatusProvider(AppFeature.bitesUpload),
    );
    if (uploadStatus.isGloballyDisabled) {
      return Scaffold(
        appBar: AppBar(
          title: Text(t.createBiteTitle),
          leading: IconButton(
            icon: const Icon(CupertinoIcons.back),
            onPressed: () => context.pop(),
          ),
        ),
        body: const FeatureDisabledView(feature: AppFeature.bitesUpload),
      );
    }

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = SleraBreakpoints.classifyWidth(width).isMediumUp;

    return Scaffold(
      appBar: AppBar(
        title: Text(t.createBiteTitle),
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
      ),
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
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.md),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: AppRadius.cardRadius,
                      border: Border.all(
                        color: AppColors.error.withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          CupertinoIcons.exclamationmark_triangle_fill,
                          color: AppColors.error,
                          size: 20,
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: Text(
                            _errorMessage!,
                            style: AppTypography.caption1.copyWith(
                              color: AppColors.error,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.md),
                ],

                // Video Selector / Preview Card
                _buildVideoSection(theme, isDark),
                const SizedBox(height: AppSpacing.lg),

                // Title Input
                Text(
                  t.biteTitle,
                  style: AppTypography.headline.copyWith(
                    fontWeight: FontWeight.bold,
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
                    fontWeight: FontWeight.bold,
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
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  dropdownColor: isDark
                      ? theme.colorScheme.surfaceContainerHighest
                      : theme.colorScheme.surface,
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
                _buildRecipeSection(theme, isDark),
                const SizedBox(height: AppSpacing.xxl),

                // Submit Button
                AdaptiveButton(
                  onPressed: _isUploading ? null : _handleSubmit,
                  child: _isUploading
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const AppleLoadingIndicator(size: 16, color: AppColors.textOnPrimary),
                            const SizedBox(width: 8),
                            Text(t.publishingBite),
                          ],
                        )
                      : Text(t.publishBite),
                ),
                const SizedBox(height: AppSpacing.huge),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoSection(ThemeData theme, bool isDark) {
    final t = AppLocalizations.of(context)!;
    if (_videoPath == null) {
      return InkWell(
        onTap: _showVideoSourceDialog,
        borderRadius: AppRadius.cardRadius,
        child: Container(
          height: 180,
          decoration: BoxDecoration(
            color: isDark
                ? theme.colorScheme.surfaceContainerHighest
                : theme.colorScheme.surfaceContainerLow,
            borderRadius: AppRadius.cardRadius,
            border: Border.all(
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
              style: BorderStyle.solid,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  CupertinoIcons.videocam_fill,
                  size: 36,
                  color: theme.colorScheme.primary,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                t.uploadVideo,
                style: AppTypography.headline.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                t.uploadVideoSubtitle,
                style: AppTypography.caption1.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final file = File(_videoPath!);
    final fileName = file.path.split(Platform.pathSeparator).last;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: isDark
            ? theme.colorScheme.surfaceContainerHighest
            : theme.colorScheme.surfaceContainerLow,
        borderRadius: AppRadius.cardRadius,
        border: Border.all(
          color: theme.colorScheme.primary.withValues(alpha: 0.5),
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: theme.colorScheme.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(
              CupertinoIcons.play_circle_fill,
              size: 32,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  t.videoSelected,
                  style: AppTypography.subheadline.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  fileName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.caption1.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: AppLocalizations.of(context)!.changeVideo,
            icon: const Icon(CupertinoIcons.arrow_2_circlepath),
            onPressed: _showVideoSourceDialog,
          ),
          IconButton(
            tooltip: AppLocalizations.of(context)!.removeAction,
            icon: const Icon(
              CupertinoIcons.trash,
              color: AppColors.error,
            ),
            onPressed: () => setState(() => _videoPath = null),
          ),
        ],
      ),
    );
  }

  Widget _buildRecipeSection(ThemeData theme, bool isDark) {
    final t = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              t.attachedRecipe,
              style: AppTypography.headline.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_selectedRecipe != null)
              TextButton(
                onPressed: _selectRecipe,
                child: Text(t.changeAction),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.xs),
        if (_selectedRecipe == null)
          InkWell(
            onTap: _selectRecipe,
            borderRadius: AppRadius.cardRadius,
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: isDark
                    ? theme.colorScheme.surfaceContainerHighest
                    : theme.colorScheme.surfaceContainerLow,
                borderRadius: AppRadius.cardRadius,
                border: Border.all(
                  color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  Icon(
                    CupertinoIcons.book,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          t.linkStructuredRecipe,
                          style: AppTypography.subheadline.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          t.linkRecipeExplanation,
                          style: AppTypography.caption1.copyWith(
                            color: theme.colorScheme.onSurface.withValues(
                              alpha: 0.6,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(CupertinoIcons.chevron_right, size: 16),
                ],
              ),
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(AppSpacing.md),
            decoration: BoxDecoration(
              color: isDark
                  ? theme.colorScheme.surfaceContainerHighest
                  : theme.colorScheme.surfaceContainerLow,
              borderRadius: AppRadius.cardRadius,
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.5),
              ),
            ),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: _selectedRecipe!.mainImageUrl != null &&
                          _selectedRecipe!.mainImageUrl!.isNotEmpty
                      ? Image.network(
                          _selectedRecipe!.mainImageUrl!,
                          width: 50,
                          height: 50,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Container(
                            width: 50,
                            height: 50,
                            color: theme.colorScheme.primary.withValues(alpha: 0.1),
                            child: const Icon(CupertinoIcons.book),
                          ),
                        )
                      : Container(
                          width: 50,
                          height: 50,
                          color: theme.colorScheme.primary.withValues(alpha: 0.1),
                          child: const Icon(CupertinoIcons.book),
                        ),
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
                        style: AppTypography.subheadline.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${_selectedRecipe!.servings} servings • ${_selectedRecipe!.ingredients.length} ingredients',
                        style: AppTypography.caption1.copyWith(
                          color: theme.colorScheme.onSurface.withValues(
                            alpha: 0.6,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    CupertinoIcons.xmark_circle,
                    color: AppColors.error,
                  ),
                  onPressed: () => setState(() => _selectedRecipe = null),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
