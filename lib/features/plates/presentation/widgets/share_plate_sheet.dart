import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../shared/utils/auth_action_guard.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/buttons/slera_filter_chip.dart';
import '../../../../shared/widgets/buttons/slera_icon_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/media/recipe_image.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';
import '../../../pantry/domain/entities/pantry_line.dart';
import '../../../pantry/presentation/providers/pantry_providers.dart';
import '../../../personalization/presentation/providers/personalization_provider.dart';
import '../../../recipe/domain/entities/recipe.dart';
import '../../../recipe/domain/entities/recipe_rating.dart';
import '../../../recipe/presentation/providers/recipe_cost_provider.dart';
import '../../../social/presentation/widgets/recipe_picker_sheet.dart';
import '../../domain/entities/plate_post.dart';
import '../providers/plate_providers.dart';
import 'slera_cook_card_canvas.dart';

/// Unified social post composer supporting standalone text/photo posts and
/// recipe-attached posts with optional star ratings and cooking tweak notes.
class SharePlateSheet extends ConsumerStatefulWidget {
  const SharePlateSheet({
    super.key,
    this.recipeId,
    this.recipeTitle,
    this.initialPlate,
    this.initialRating,
    this.startWithRating = false,
  });

  final String? recipeId;
  final String? recipeTitle;
  final PlatePost? initialPlate;
  final RecipeRating? initialRating;
  final bool startWithRating;

  static Future<void> show(
    BuildContext context, {
    String? recipeId,
    String? recipeTitle,
    PlatePost? initialPlate,
    RecipeRating? initialRating,
    bool startWithRating = false,
  }) {
    final t = AppLocalizations.of(context)!;
    final isEditing = initialPlate != null || initialRating != null;
    return AppBottomSheet.show(
      context: context,
      title: isEditing ? t.plateEditTitle : t.shareYourPlateTitle,
      useNavbarPadding: true,
      child: SharePlateSheet(
        recipeId: recipeId,
        recipeTitle: recipeTitle,
        initialPlate: initialPlate,
        initialRating: initialRating,
        startWithRating: startWithRating,
      ),
    );
  }

  @override
  ConsumerState<SharePlateSheet> createState() => _SharePlateSheetState();
}

class _SharePlateSheetState extends ConsumerState<SharePlateSheet> {
  final _captionController = TextEditingController();
  final _tweakController = TextEditingController();
  final _picker = ImagePicker();

  String? _attachedRecipeId;
  String? _attachedRecipeTitle;
  bool _includeRating = false;
  int _rating = 5;
  final List<String> _photoItems = <String>[];
  bool _isPublic = true;
  bool _isSubmitting = false;

  bool get _hasAttachedRecipe =>
      _attachedRecipeId != null && _attachedRecipeId!.trim().isNotEmpty;

  @override
  void initState() {
    super.initState();
    final plate = widget.initialPlate;
    final legacyRating = widget.initialRating;
    if (plate != null) {
      _attachedRecipeId = plate.hasAttachedRecipe ? plate.recipeId : null;
      _attachedRecipeTitle = plate.hasAttachedRecipe ? plate.recipeTitle : null;
      _includeRating = plate.hasRating;
      _rating = (plate.rating ?? 5.0).round().clamp(1, 5);
      _captionController.text = plate.caption;
      _tweakController.text = plate.tweakNote ?? '';
      _photoItems.addAll(plate.effectivePhotoUrls);
      _isPublic = plate.isPublic;
    } else if (legacyRating != null) {
      _attachedRecipeId = widget.recipeId?.trim();
      _attachedRecipeTitle = widget.recipeTitle?.trim();
      _includeRating = true;
      _rating = legacyRating.rating.round().clamp(1, 5);
      _captionController.text = legacyRating.comment;
      _tweakController.text = legacyRating.notes ?? '';
      _photoItems.addAll(legacyRating.imageUrls.take(4));
    } else {
      final rawId = widget.recipeId?.trim();
      if (rawId != null && rawId.isNotEmpty) {
        _attachedRecipeId = rawId.contains('_var_')
            ? rawId.split('_var_').first
            : rawId;
        _attachedRecipeTitle = widget.recipeTitle?.trim();
      }
      _includeRating = widget.startWithRating && _hasAttachedRecipe;
    }
  }

  @override
  void dispose() {
    _captionController.dispose();
    _tweakController.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    if (_photoItems.length >= 4) return;
    final t = AppLocalizations.of(context)!;
    final source = await AppBottomSheet.showImageSourcePicker(
      context,
      title: t.plateAddPhoto,
    );
    if (source == null || !mounted) return;

    if (source == ImageSource.gallery) {
      final picked = await _picker.pickMultiImage(imageQuality: 85);
      if (picked.isEmpty || !mounted) return;
      final remaining = 4 - _photoItems.length;
      setState(() {
        _photoItems.addAll(picked.take(remaining).map((file) => file.path));
      });
      return;
    }

    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked == null || !mounted) return;
    setState(() => _photoItems.add(picked.path));
  }

  Future<void> _pickRecipe() async {
    final selected = await RecipePickerSheet.show(
      context,
      selectedRecipeId: _attachedRecipeId,
    );
    if (selected == null || !mounted) return;
    final cleanId = selected.id.contains('_var_')
        ? selected.id.split('_var_').first
        : selected.id;
    setState(() {
      _attachedRecipeId = cleanId;
      _attachedRecipeTitle = selected.title;
      if (widget.startWithRating) {
        _includeRating = true;
      }
    });
  }

  Future<void> _openCookCardPreview() async {
    final t = AppLocalizations.of(context)!;
    final user = ref.read(authStateProvider).value;
    final personalization = ref.read(personalizationProvider).asData?.value;
    final pantryLines =
        ref.read(pantryLinesProvider).asData?.value ?? const <PantryLine>[];

    Recipe? attachedRecipe;
    RecipeCostState? recipeCost;
    if (_hasAttachedRecipe) {
      try {
        attachedRecipe = await ref.read(
          quotedRecipeProvider(_attachedRecipeId!).future,
        );
      } catch (_) {}
      if (attachedRecipe != null) {
        final costReq = RecipeCostRequest.forRecipe(
          attachedRecipe,
          region: personalization?.region,
          currency: personalization?.currency,
        );
        recipeCost = ref.read(recipeCostProvider(costReq));
      }
    }

    if (!mounted) return;
    final authorName = user != null
        ? (user.displayName.trim().isNotEmpty
              ? user.displayName.trim()
              : (user.username.trim().isNotEmpty
                    ? user.username.trim()
                    : 'Chef'))
        : null;
    final captionText = _captionController.text.trim();
    final tweakText = _tweakController.text.trim();

    final cardData = buildInMemoryCookCardData(
      t: t,
      fallbackTitle: _attachedRecipeTitle?.trim().isNotEmpty == true
          ? _attachedRecipeTitle!.trim()
          : (captionText.isNotEmpty ? captionText : t.cookCardPreviewTitle),
      photoUrl: _photoItems.isNotEmpty ? _photoItems.first : null,
      recipe: attachedRecipe,
      recipeCost: recipeCost,
      pantryLines: pantryLines,
      personalization: personalization,
      rating: _hasAttachedRecipe && _includeRating ? _rating.toDouble() : null,
      tweakNote: tweakText.isNotEmpty ? tweakText : null,
      authorName: authorName,
      sharePlateId: widget.initialPlate?.id,
      shareCaption: captionText.isNotEmpty ? captionText : null,
    );

    await SleraCookCardPreviewSheet.show(context, data: cardData);
  }

  Future<void> _submit() async {
    if (!requireSignedInUser(context, ref, popCurrentSheet: true)) return;
    final user = ref.read(authStateProvider).value;
    if (user == null || _isSubmitting) return;

    final caption = _captionController.text.trim();
    if (caption.isEmpty && _photoItems.isEmpty && !_hasAttachedRecipe) {
      return;
    }

    final t = AppLocalizations.of(context)!;
    setState(() => _isSubmitting = true);

    try {
      final storage = ref.read(storageServiceProvider);
      final uploadedUrls = <String>[];
      for (final item in _photoItems.take(4)) {
        if (item.startsWith('https://')) {
          uploadedUrls.add(item);
        } else {
          final uploaded = await storage.uploadRecipeImage(
            userId: user.id,
            filePath: item,
            isPublic: _isPublic,
          );
          if (uploaded.isNotEmpty) {
            uploadedUrls.add(uploaded);
          }
        }
      }

      final parentRecipeId = _hasAttachedRecipe
          ? (_attachedRecipeId!.contains('_var_')
                ? _attachedRecipeId!.split('_var_').first
                : _attachedRecipeId!.trim())
          : null;
      final attachedTitle = _hasAttachedRecipe
          ? (_attachedRecipeTitle?.trim().isNotEmpty == true
                ? _attachedRecipeTitle!.trim()
                : 'Recipe')
          : null;
      final double? effectiveRating =
          parentRecipeId != null && _includeRating
              ? _rating.clamp(1, 5).toDouble()
              : null;

      final authorName = user.displayName.trim().isNotEmpty
          ? user.displayName.trim()
          : (user.username.trim().isNotEmpty ? user.username.trim() : 'Chef');

      final existingPlate = widget.initialPlate;
      if (existingPlate != null && existingPlate.id.isNotEmpty) {
        await ref.read(plateRepositoryProvider).updatePlate(
              existingPlate.id,
              recipeId: parentRecipeId,
              recipeTitle: attachedTitle,
              caption: caption,
              tweakNote: parentRecipeId != null ? _tweakController.text.trim() : null,
              rating: effectiveRating,
              photoUrls: uploadedUrls,
              visibility: _isPublic ? 'public' : 'private',
            );
      } else {
        final post = PlatePost(
          id: '',
          userId: user.id,
          recipeId: parentRecipeId,
          recipeTitle: attachedTitle,
          caption: caption,
          tweakNote: parentRecipeId != null ? _tweakController.text.trim() : null,
          rating: effectiveRating,
          photoUrl: uploadedUrls.isNotEmpty ? uploadedUrls.first : null,
          photoUrls: uploadedUrls,
          visibility: _isPublic ? 'public' : 'private',
          createdAt: DateTime.now(),
          authorName: authorName,
          authorAvatarUrl: user.avatarUrl,
        );

        await ref.read(plateRepositoryProvider).createPlate(post);
      }

      // Sync to public recipe_ratings only when the Post is public, has an
      // attached recipe, and includes a star rating.
      if (_isPublic && parentRecipeId != null && effectiveRating != null) {
        try {
          final cookCount =
              ref.read(cookCountProvider(parentRecipeId)).asData?.value ?? 1;
          final existingRating = widget.initialRating;
          if (existingRating != null && existingRating.id.isNotEmpty) {
            await FirebaseFirestore.instance
                .collection('recipe_ratings')
                .doc(existingRating.id)
                .update({
                  'rating': effectiveRating,
                  'comment': caption,
                  'notes': _tweakController.text.trim(),
                  'imageUrls': uploadedUrls,
                  'updatedAt': FieldValue.serverTimestamp(),
                });
          } else {
            final existingSnap = await FirebaseFirestore.instance
                .collection('recipe_ratings')
                .where('recipeId', isEqualTo: parentRecipeId)
                .where('userId', isEqualTo: user.id)
                .limit(1)
                .get();
            if (existingSnap.docs.isNotEmpty) {
              await existingSnap.docs.first.reference.update({
                'rating': effectiveRating,
                'comment': caption,
                'notes': _tweakController.text.trim(),
                'imageUrls': uploadedUrls,
                'updatedAt': FieldValue.serverTimestamp(),
              });
            } else {
              final rating = RecipeRating(
                id: '',
                recipeId: parentRecipeId,
                userId: user.id,
                username: user.username,
                avatarUrl: user.avatarUrl,
                rating: effectiveRating,
                comment: caption,
                notes: _tweakController.text.trim(),
                imageUrls: uploadedUrls,
                createdAt: DateTime.now(),
                cookCountAtTime: cookCount,
              );
              await FirebaseFirestore.instance
                  .collection('recipe_ratings')
                  .add(rating.toMap());
            }
          }
        } catch (_) {}
      }

      ref.invalidate(publicPlatesProvider);
      ref.invalidate(followingPlatesProvider);
      if (parentRecipeId != null) {
        ref.invalidate(recipePlatesProvider(parentRecipeId));
      }

      if (!mounted) return;
      Navigator.of(context).pop();
      SleraToast.success(context, t.platePostedSuccess);
    } catch (e) {
      if (!mounted) return;
      SleraToast.error(context, t.failedToSaveRating(e.toString()));
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final canSubmit = !_isSubmitting &&
        (_captionController.text.trim().isNotEmpty ||
            _photoItems.isNotEmpty ||
            _hasAttachedRecipe);

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          t.shareYourPlateSubtitle,
          style: AppTypography.caption1.copyWith(color: ext.textSecondary),
        ),
        const SizedBox(height: AppSpacing.md),
        AppTextField(
          controller: _captionController,
          maxLines: 3,
          hintText: _hasAttachedRecipe ? t.plateCaptionHint : t.postComposerHint,
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: AppSpacing.sm),
        if (_photoItems.isNotEmpty) ...[
          SizedBox(
            height: 104,
            child: ListView.separated(
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              scrollDirection: Axis.horizontal,
              itemCount: _photoItems.length + (_photoItems.length < 4 ? 1 : 0),
              separatorBuilder: (_, _) => const SizedBox(width: AppSpacing.sm),
              itemBuilder: (context, index) {
                if (index >= _photoItems.length) {
                  return SleraButton.tonal(
                    size: SleraButtonSize.small,
                    icon: const AppIcon(
                      AppIcons.camera,
                      size: AppIconSize.inline,
                    ),
                    label: t.add,
                    onPressed: _isSubmitting ? null : _pickPhoto,
                  );
                }
                final path = _photoItems[index];
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: AppRadius.mdRadius,
                      child: RecipeImage(
                        url: path,
                        width: 104,
                        height: 104,
                        borderRadius: AppRadius.mdRadius,
                        enableFullscreen: true,
                        galleryUrls: _photoItems,
                      ),
                    ),
                    Positioned(
                      top: AppSpacing.xxs,
                      right: AppSpacing.xxs,
                      child: DecoratedBox(
                        decoration: const BoxDecoration(
                          color: AppColors.overlayMid,
                          shape: BoxShape.circle,
                        ),
                        child: SleraIconButton.ghost(
                          appIcon: AppIcons.close,
                          size: SleraIconButtonSize.small,
                          iconColor: AppColors.textOnDark,
                          onPressed: () =>
                              setState(() => _photoItems.removeAt(index)),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        Wrap(
          spacing: AppSpacing.xs,
          runSpacing: AppSpacing.xs,
          children: [
            if (_photoItems.isEmpty)
              SleraButton.tonal(
                size: SleraButtonSize.small,
                label: t.plateAddPhotos,
                icon: const AppIcon(AppIcons.camera, size: AppIconSize.inline),
                onPressed: _isSubmitting ? null : _pickPhoto,
              ),
            SleraButton.tonal(
              size: SleraButtonSize.small,
              label: t.postAttachRecipe,
              icon: const AppIcon(AppIcons.recipes, size: AppIconSize.inline),
              onPressed: _isSubmitting ? null : _pickRecipe,
            ),
          ],
        ),
        if (_hasAttachedRecipe) ...[
          const SizedBox(height: AppSpacing.sm),
          SleraCard.tonal(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm,
              vertical: AppSpacing.xs,
            ),
            child: Row(
              children: [
                AppIcon(
                  AppIcons.recipes,
                  size: AppIconSize.inline,
                  color: ext.primaryText,
                ),
                const SizedBox(width: AppSpacing.xs),
                Expanded(
                  child: Text(
                    _attachedRecipeTitle?.isNotEmpty == true
                        ? _attachedRecipeTitle!
                        : t.recipe,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.footnoteEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                ),
                SleraIconButton.ghost(
                  appIcon: AppIcons.close,
                  size: SleraIconButtonSize.small,
                  onPressed: _isSubmitting
                      ? null
                      : () => setState(() {
                            _attachedRecipeId = null;
                            _attachedRecipeTitle = null;
                            _includeRating = false;
                            _tweakController.clear();
                          }),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              SleraFilterChip(
                label: t.postAddRating,
                selected: _includeRating,
                onSelected: () =>
                    setState(() => _includeRating = !_includeRating),
              ),
            ],
          ),
          if (_includeRating) ...[
            const SizedBox(height: AppSpacing.xs),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (index) {
                final starValue = index + 1;
                final filled = _rating >= starValue;
                return SleraIconButton.ghost(
                  appIcon: AppIcons.star,
                  selected: filled,
                  iconColor: filled ? ext.starColor : ext.textTertiary,
                  size: SleraIconButtonSize.large,
                  onPressed: () => setState(() => _rating = starValue),
                );
              }),
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          AppTextField(
            controller: _tweakController,
            maxLines: 2,
            labelText: t.plateTweakNoteLabel,
            hintText: t.plateTweakNoteHint,
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        Row(
          children: [
            SleraFilterChip(
              label: t.plateVisibilityPublic,
              selected: _isPublic,
              onSelected: () => setState(() => _isPublic = true),
            ),
            const SizedBox(width: AppSpacing.xs),
            SleraFilterChip(
              label: t.plateVisibilityPrivate,
              selected: !_isPublic,
              onSelected: () => setState(() => _isPublic = false),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        if (canSubmit) ...[
          SleraButton.tonal(
            label: t.shareCookCardAction,
            icon: const AppIcon(AppIcons.camera, size: AppIconSize.inline),
            width: double.infinity,
            onPressed: _isSubmitting ? null : _openCookCardPreview,
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
        SleraButton.filled(
          label: t.platePostAction,
          isLoading: _isSubmitting,
          width: double.infinity,
          onPressed: canSubmit ? _submit : null,
        ),
      ],
    );
  }
}
