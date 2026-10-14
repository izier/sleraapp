import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../domain/entities/recipe.dart';
import '../providers/creator_claim_provider.dart';

class CreatorClaimSheet extends ConsumerStatefulWidget {
  const CreatorClaimSheet({super.key, required this.recipe});

  final Recipe recipe;

  static Future<void> show(BuildContext context, Recipe recipe) {
    return AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.claimRecipeAuthorship,
      child: CreatorClaimSheet(recipe: recipe),
    );
  }

  @override
  ConsumerState<CreatorClaimSheet> createState() => _CreatorClaimSheetState();
}

class _CreatorClaimSheetState extends ConsumerState<CreatorClaimSheet> {
  late final TextEditingController _handleController;
  bool _isClaiming = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final user = ref.read(authStateProvider).value;
    _handleController = TextEditingController(
      text: user?.username.isNotEmpty == true
          ? user!.username
          : user?.displayName ?? '',
    );
  }

  @override
  void dispose() {
    _handleController.dispose();
    super.dispose();
  }

  Future<void> _submitClaim() async {
    final t = AppLocalizations.of(context);
    final handle = _handleController.text.trim();
    if (handle.isEmpty) {
      setState(() => _errorMessage = t?.enterCreatorHandlePrompt ?? 'Please enter your creator handle');
      return;
    }

    setState(() {
      _isClaiming = true;
      _errorMessage = null;
    });

    try {
      final service = ref.read(creatorClaimServiceProvider);
      final success = await service.claimRecipe(
        recipeId: widget.recipe.id,
        creatorHandle: handle,
      );

      if (mounted) {
        if (success) {
          Navigator.pop(context);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                t?.recipeClaimedSuccess ?? '👑 Recipe successfully claimed! Authorship updated.',
              ),
              backgroundColor: AppColors.success,
            ),
          );
        } else {
          setState(() {
            _isClaiming = false;
            _errorMessage = t?.claimVerificationFailed ?? 'Claim verification failed.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isClaiming = false;
          _errorMessage = t?.claimSubmissionFailed ?? 'Failed to submit claim request.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);
    final originalAuthor =
        widget.recipe.sourceAuthor ??
        widget.recipe.authorName ??
        t.unknownCreator;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(
          CupertinoIcons.checkmark_seal_fill,
          color: AppColors.star,
          size: 40,
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          t.originalImportedCreator(originalAuthor),
          style: AppTypography.subheadline.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppSpacing.lg),
        AppTextField(
          controller: _handleController,
          labelText: t.verifiedSocialHandle,
          hintText: '@chef_name',
          prefixIcon: CupertinoIcons.at,
        ),
        if (_errorMessage != null) ...[
          const SizedBox(height: AppSpacing.sm),
          Text(
            _errorMessage!,
            style: AppTypography.caption1.copyWith(color: theme.colorScheme.error),
            textAlign: TextAlign.center,
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        CupertinoButton.filled(
          onPressed: _isClaiming ? null : _submitClaim,
          child: _isClaiming
              ? const CupertinoActivityIndicator()
              : Text(t.verifyAndClaimRecipe),
        ),
      ],
    );
  }
}
