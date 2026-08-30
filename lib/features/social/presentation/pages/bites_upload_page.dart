import 'dart:io';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../shared/widgets/buttons/adaptive_button.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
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

  final List<Map<String, String>> _categories = const [
    {'value': 'cooking_hacks', 'label': 'Cooking Hacks'},
    {'value': 'quick_meals', 'label': 'Quick Meals'},
    {'value': 'urban_garden', 'label': 'Urban Garden'},
    {'value': 'hardware_review', 'label': 'Hardware Review'},
    {'value': 'baking', 'label': 'Baking & Pastry'},
    {'value': 'street_food', 'label': 'Street Food'},
    {'value': 'other', 'label': 'Other'},
  ];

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

  void _showVideoSourceDialog() {
    showCupertinoModalPopup<void>(
      context: context,
      builder: (context) => CupertinoActionSheet(
        title: const Text('Add Video to Bite'),
        actions: [
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _pickVideo(ImageSource.camera);
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.video_camera),
                SizedBox(width: 8),
                Text('Record Video'),
              ],
            ),
          ),
          CupertinoActionSheetAction(
            onPressed: () {
              Navigator.pop(context);
              _pickVideo(ImageSource.gallery);
            },
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(CupertinoIcons.photo_on_rectangle),
                SizedBox(width: 8),
                Text('Choose from Gallery'),
              ],
            ),
          ),
        ],
        cancelButton: CupertinoActionSheetAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
      ),
    );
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
    final user = ref.read(authStateProvider).value;
    if (user == null) {
      setState(() => _errorMessage = 'You must be signed in to upload a Bite.');
      return;
    }

    if (_videoPath == null || _videoPath!.trim().isEmpty) {
      setState(() => _errorMessage = 'Please select a video file.');
      return;
    }

    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _errorMessage = 'Please enter a title for your Bite.');
      return;
    }

    if (_selectedRecipe == null) {
      setState(
        () => _errorMessage =
            'Please attach a recipe to your Bite. Slera Bites connect directly to cookable recipes.',
      );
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
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            behavior: SnackBarBehavior.floating,
            backgroundColor: AppColors.success,
            content: Row(
              children: [
                Icon(
                  CupertinoIcons.check_mark_circled_solid,
                  color: Colors.white,
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Bite published! It is now submitted and ready for cooking.',
                  ),
                ),
              ],
            ),
          ),
        );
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
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = SleraBreakpoints.classifyWidth(width).isMediumUp;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Bite'),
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
                  'Bite Title',
                  style: AppTypography.headline.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppTextField(
                  controller: _titleController,
                  maxLength: 100,
                  hintText: 'e.g. 5-Minute Crispy Garlic Fried Rice',
                ),
                const SizedBox(height: AppSpacing.md),

                // Caption / Description Input
                Text(
                  'Caption & Kitchen Tips',
                  style: AppTypography.headline.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                AppTextField(
                  controller: _captionController,
                  maxLines: 3,
                  maxLength: 500,
                  hintText:
                      'Share the secret techniques, substitutions, or cooking tips for this Bite...',
                ),
                const SizedBox(height: AppSpacing.md),

                // Category Selector
                Text(
                  'Category',
                  style: AppTypography.headline.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                DropdownButtonFormField<String>(
                  initialValue: _selectedCategory,
                  dropdownColor: isDark
                      ? theme.colorScheme.surfaceContainerHighest
                      : Colors.white,
                  items: _categories.map((cat) {
                    return DropdownMenuItem<String>(
                      value: cat['value'],
                      child: Text(cat['label']!),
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
                      ? const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AppleLoadingIndicator(size: 16, color: Colors.white),
                            SizedBox(width: 8),
                            Text('Publishing Bite...'),
                          ],
                        )
                      : const Text('Publish Bite'),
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
                'Upload Video',
                style: AppTypography.headline.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Record or select a video from gallery (Max 3 min)',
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
                  'Video Selected',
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
            tooltip: 'Change Video',
            icon: const Icon(CupertinoIcons.arrow_2_circlepath),
            onPressed: _showVideoSourceDialog,
          ),
          IconButton(
            tooltip: 'Remove',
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Attached Recipe',
              style: AppTypography.headline.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_selectedRecipe != null)
              TextButton(
                onPressed: _selectRecipe,
                child: const Text('Change'),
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
                          'Link a Structured Recipe',
                          style: AppTypography.subheadline.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          'Allows viewers to cook, shop ingredients, and follow steps',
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
