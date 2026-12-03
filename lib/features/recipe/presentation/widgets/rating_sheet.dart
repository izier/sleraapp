import 'package:slera/app/theme/app_theme.dart';
import 'package:slera/shared/widgets/buttons/slera_button.dart';
import 'package:slera/shared/widgets/buttons/slera_icon_button.dart';
import 'package:slera/shared/widgets/modals/app_bottom_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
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
    final ext = AppThemeExtension.of(context);
    final user = ref.watch(authStateProvider).value;
    final cookCountAsync = ref.watch(cookCountProvider(widget.recipeId));

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.recipeTitle,
          style: AppTypography.subheadline.copyWith(color: ext.textPrimary),
          textAlign: TextAlign.center,
        ),
        cookCountAsync.when(
          data: (int count) => Padding(
            padding: const EdgeInsets.only(top: AppSpacing.xs),
            child: Text(
              t.youHaveCookedThisRecipe(count),
              style: AppTypography.labelSmall.copyWith(color: ext.primaryText),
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
            final filled = (_rating ?? 0) >= starValue;
            return SleraIconButton.ghost(
              appIcon: AppIcons.star,
              selected: filled,
              iconColor: filled ? ext.starColor : ext.textTertiary,
              size: SleraIconButtonSize.large,
              onPressed: () => setState(() => _rating = starValue),
            );
          }),
        ),
        if (_rating != null)
          SleraButton.ghost(
            onPressed: () => setState(() => _rating = null),
            label: t.clearRating,
            size: SleraButtonSize.small,
          ),
        const SizedBox(height: AppSpacing.xl),
        AppTextField(
          controller: _commentController,
          maxLines: 2,
          labelText: t.comments,
          hintText: t.addAComment,
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _notesController,
          maxLines: 2,
          labelText: t.notes,
          hintText: t.recipeNotesHint,
        ),
        const SizedBox(height: AppSpacing.md),
        if (_localImagePaths.isNotEmpty)
          SizedBox(
            height: 80,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              clipBehavior: Clip.none,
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
                        borderRadius: AppRadius.mdRadius,
                        enableFullscreen: true,
                        galleryUrls: _localImagePaths,
                      ),
                      Positioned(
                        top: 0,
                        right: 0,
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () =>
                              setState(() => _localImagePaths.removeAt(index)),
                          child: Padding(
                            padding: const EdgeInsets.all(AppSpacing.xs),
                            child: Container(
                              padding: const EdgeInsets.all(AppSpacing.xs),
                              decoration: const BoxDecoration(
                                color: AppColors.overlayMid,
                                shape: BoxShape.circle,
                              ),
                              child: const AppIcon(
                                AppIcons.close,
                                size: AppIconSize.micro,
                                color: AppColors.textOnDark,
                              ),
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
        SleraButton.ghost(
          onPressed: _pickImage,
          icon: const AppIcon(AppIcons.camera, size: AppIconSize.inline),
          label: t.addPhoto,
          width: double.infinity,
        ),
        const SizedBox(height: AppSpacing.xl),
        SleraButton.filled(
          isLoading: _isSubmitting,
          label: t.save,
          width: double.infinity,
          onPressed: _isSubmitting || (_rating ?? 0) < 1
              ? null
              : () async {
                  if (!requireSignedInUser(
                    context,
                    ref,
                    popCurrentSheet: true,
                  )) {
                    return;
                  }
                  if (user == null) return;

                  setState(() => _isSubmitting = true);

                  try {
                    final storage = ref.read(storageServiceProvider);
                    final imageUrls = _localImagePaths.isEmpty
                        ? const <String>[]
                        : await Future.wait(
                            _localImagePaths.map(
                              (path) => storage.uploadRecipeImage(
                                userId: user.id,
                                filePath: path,
                                isPublic: true,
                              ),
                            ),
                          );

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
                      SleraToast.error(
                        context,
                        t.failedToSaveRating(errorMessage),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isSubmitting = false);
                  }
                },
        ),
      ],
    );
  }
}
