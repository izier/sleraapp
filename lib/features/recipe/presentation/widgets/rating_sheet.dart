import 'package:slera/app/theme/tokens/app_typography.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';
import '../../domain/entities/recipe_rating.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RatingSheet extends ConsumerStatefulWidget {
  const RatingSheet({
    super.key,
    required this.recipeId,
    required this.recipeTitle,
    this.initialRating,
  });

  final String recipeId;
  final String recipeTitle;
  final RecipeRating? initialRating;

  static Future<void> show(
    BuildContext context,
    String recipeId,
    String recipeTitle, {
    RecipeRating? initialRating,
  }) {
    final t = AppLocalizations.of(context)!;
    return AppBottomSheet.show(
      context: context,
      title: initialRating != null ? 'Edit Rating' : t.enjoyYourMeal,
      child: RatingSheet(
        recipeId: recipeId,
        recipeTitle: recipeTitle,
        initialRating: initialRating,
      ),
    );
  }

  @override
  ConsumerState<RatingSheet> createState() => _RatingSheetState();
}

class _RatingSheetState extends ConsumerState<RatingSheet> {
  int? _rating;
  final _commentController = TextEditingController();
  final _notesController = TextEditingController();
  final _picker = ImagePicker();
  final List<String> _localImagePaths = [];
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialRating != null) {
      _rating = widget.initialRating!.rating.toInt();
      _commentController.text = widget.initialRating!.comment;
      _notesController.text = widget.initialRating!.notes ?? '';
      // Image editing is more complex, might need more work if we want to allow removing old images
    }
  }

  @override
  void dispose() {
    _commentController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final images = await _picker.pickMultiImage();
    if (images.isNotEmpty) {
      setState(() {
        _localImagePaths.addAll(images.map((e) => e.path));
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final user = ref.watch(authStateProvider).value;
    final cookCountAsync = ref.watch(cookCountProvider(widget.recipeId));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.enjoyYourMeal,
          style: AppTypography.headline.copyWith(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          widget.recipeTitle,
          style: AppTypography.subheadline,
          textAlign: TextAlign.center,
        ),
        cookCountAsync.when(
          data: (int count) => Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              t.youHaveCookedThisRecipe(count),
              style: AppTypography.labelSmall.copyWith(
                color: theme.colorScheme.primary,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          loading: () => const SizedBox.shrink(),
          error: (_, _) => const SizedBox.shrink(),
        ),
        const SizedBox(height: AppSpacing.xl),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(5, (index) {
            final starValue = index + 1;
            return IconButton(
              icon: Icon(
                (_rating ?? 0) >= starValue
                    ? CupertinoIcons.star_fill
                    : CupertinoIcons.star,
                color: (_rating ?? 0) >= starValue
                    ? AppColors.star
                    : theme.colorScheme.outline,
                size: 32,
              ),
              onPressed: () => setState(() => _rating = starValue),
            );
          }),
        ),
        if (_rating != null)
          TextButton(
            onPressed: () => setState(() => _rating = null),
            child: Text(t.clearRating),
          ),
        const SizedBox(height: AppSpacing.xl),
        TextField(
          controller: _commentController,
          maxLines: 2,
          style: AppTypography.subheadline,
          decoration: InputDecoration(
            labelText: t.comments,
            hintText: t.addAComment,
            labelStyle: AppTypography.labelMedium,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          controller: _notesController,
          maxLines: 2,
          style: AppTypography.subheadline,
          decoration: InputDecoration(
            labelText: t.notes,
            hintText: t.recipeNotesHint,
            labelStyle: AppTypography.labelMedium,
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        if (_localImagePaths.isNotEmpty)
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _localImagePaths.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.sm),
                  child: Stack(
                    children: [
                      RecipeImage(
                        url: _localImagePaths[index],
                        width: 80,
                        height: 80,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        enableFullscreen: true,
                        galleryUrls: _localImagePaths,
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: GestureDetector(
                          onTap: () =>
                              setState(() => _localImagePaths.removeAt(index)),
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                              color: Colors.black54,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              CupertinoIcons.xmark,
                              size: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
        TextButton.icon(
          onPressed: _pickImage,
          icon: const Icon(CupertinoIcons.camera),
          label: Text(t.addPhoto, style: AppTypography.buttonMedium),
        ),
        const SizedBox(height: AppSpacing.xl),
        FilledButton(
          onPressed: _isSubmitting
              ? null
              : () async {
                  if (user == null) return;

                  setState(() => _isSubmitting = true);

                  try {
                    final storage = ref.read(storageServiceProvider);
                    final List<String> imageUrls = [];
                    for (final path in _localImagePaths) {
                      final url = await storage.uploadRecipeImage(
                        userId: user.id,
                        filePath: path,
                      );
                      imageUrls.add(url);
                    }

                    final cookCount = cookCountAsync.asData?.value ?? 0;
                    final parentRecipeId = widget.recipeId.contains('_var_')
                        ? widget.recipeId.split('_var_').first
                        : widget.recipeId;

                    final rating = RecipeRating(
                      id: widget.initialRating?.id ?? '',
                      recipeId: parentRecipeId,
                      userId: user.id,
                      username: user.username,
                      avatarUrl: user.avatarUrl,
                      rating: (_rating ?? 0).toDouble(),
                      comment: _commentController.text,
                      notes: _notesController.text,
                      imageUrls: [
                        ...?widget.initialRating?.imageUrls,
                        ...imageUrls,
                      ],
                      createdAt:
                          widget.initialRating?.createdAt ?? DateTime.now(),
                      cookCountAtTime: cookCount,
                    );

                    if (widget.initialRating != null) {
                      await FirebaseFirestore.instance
                          .collection('recipe_ratings')
                          .doc(widget.initialRating!.id)
                          .update(rating.toMap());
                    } else {
                      await FirebaseFirestore.instance
                          .collection('recipe_ratings')
                          .add(rating.toMap());
                    }

                    if (context.mounted) Navigator.pop(context);
                  } catch (e) {
                    if (context.mounted) {
                      // Item 10 Fix: Sanitize error message to avoid type errors with non-Dart exceptions
                      final errorMessage = e.toString();
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(t.failedToSaveRating(errorMessage)),
                        ),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isSubmitting = false);
                  }
                },
          child: _isSubmitting
              ? const AppleSmallLoadingIndicator()
              : Text(t.save, style: AppTypography.buttonMedium),
        ),
      ],
    );
  }
}
