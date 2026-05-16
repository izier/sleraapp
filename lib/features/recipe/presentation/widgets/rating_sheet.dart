import 'dart:io';

import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_radius.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../shared/widgets/loading/apple_loading_indicator.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../cooking/presentation/providers/cooking_provider.dart';
import '../../domain/entities/recipe_rating.dart';
import '../../../social/presentation/providers/social_actions_provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RatingSheet extends ConsumerStatefulWidget {
  const RatingSheet({
    super.key,
    required this.recipeId,
    required this.recipeTitle,
  });

  final String recipeId;
  final String recipeTitle;

  static Future<void> show(BuildContext context, String recipeId, String recipeTitle) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      builder: (context) => RatingSheet(recipeId: recipeId, recipeTitle: recipeTitle),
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

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.xl,
        left: AppSpacing.lg,
        right: AppSpacing.lg,
        top: AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            t.enjoyYourMeal,
            style: theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            widget.recipeTitle,
            style: theme.textTheme.titleMedium,
            textAlign: TextAlign.center,
          ),
          cookCountAsync.when(
            data: (int count) => Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xs),
              child: Text(
                'You have cooked this recipe $count times',
                style: theme.textTheme.labelSmall?.copyWith(color: theme.colorScheme.primary),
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
                  (_rating ?? 0) >= starValue ? CupertinoIcons.star_fill : CupertinoIcons.star,
                  color: (_rating ?? 0) >= starValue ? Colors.amber : theme.colorScheme.outline,
                  size: 32,
                ),
                onPressed: () => setState(() => _rating = starValue),
              );
            }),
          ),
          if (_rating != null)
            TextButton(
              onPressed: () => setState(() => _rating = null),
              child: const Text('Clear Rating'),
            ),
          const SizedBox(height: AppSpacing.xl),
          TextField(
            controller: _commentController,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: t.comments,
              hintText: t.addAComment,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _notesController,
            maxLines: 2,
            decoration: InputDecoration(
              labelText: t.notes,
              hintText: t.recipeNotesHint,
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
                        ClipRRect(
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          child: kIsWeb
                              ? Image.network(_localImagePaths[index], width: 80, height: 80, fit: BoxFit.cover)
                              : Image.file(File(_localImagePaths[index]), width: 80, height: 80, fit: BoxFit.cover),
                        ),
                        Positioned(
                          top: 0,
                          right: 0,
                          child: GestureDetector(
                            onTap: () => setState(() => _localImagePaths.removeAt(index)),
                            child: Container(
                              padding: const EdgeInsets.all(2),
                              decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                              child: const Icon(CupertinoIcons.xmark, size: 12, color: Colors.white),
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
            label: Text(t.addPhoto),
          ),
          const SizedBox(height: AppSpacing.xl),
          FilledButton(
            onPressed: _isSubmitting ? null : () async {
              if (user == null) return;
              
              setState(() => _isSubmitting = true);
              
              try {
                final storage = ref.read(storageServiceProvider);
                final List<String> imageUrls = [];
                for (final path in _localImagePaths) {
                  final url = await storage.uploadRecipeImage(userId: user.id, filePath: path);
                  imageUrls.add(url);
                }
                
                final cookCount = cookCountAsync.asData?.value ?? 0;
                
                final rating = RecipeRating(
                  id: '',
                  recipeId: widget.recipeId,
                  userId: user.id,
                  username: user.username,
                  avatarUrl: user.avatarUrl,
                  rating: (_rating ?? 0).toDouble(),
                  comment: _commentController.text,
                  notes: _notesController.text,
                  imageUrls: imageUrls,
                  createdAt: DateTime.now(),
                  cookCountAtTime: cookCount,
                );
                
                await FirebaseFirestore.instance.collection('recipe_ratings').add(rating.toMap());
                
                // Also post a comment if description is provided
                if (_commentController.text.isNotEmpty) {
                  final ratingStar = _rating != null ? '${'⭐' * _rating!} ' : '';
                  final ratingText = '$ratingStar${_commentController.text}';
                  await ref.read(socialActionsProvider.notifier).postComment(widget.recipeId, ratingText);
                }
                
                if (context.mounted) Navigator.pop(context);
              } catch (e) {
                if (context.mounted) {
                  // Item 10 Fix: Sanitize error message to avoid type errors with non-Dart exceptions
                  final errorMessage = e.toString();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to save rating: $errorMessage')),
                  );
                }
              } finally {
                if (mounted) setState(() => _isSubmitting = false);
              }
            },
            child: _isSubmitting 
              ? const AppleSmallLoadingIndicator() 
              : Text(t.save),
          ),
        ],
      ),
    );
  }
}
