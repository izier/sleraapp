import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../app/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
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
          SleraToast.success(
            context,
            t?.recipeClaimedSuccess ?? '👑 Recipe successfully claimed! Authorship updated.',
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
        const AppIcon(
          AppIcons.verifiedSeal,
          selected: true,
          color: AppColors.star,
          size: AppIconSize.hero,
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
          prefixIcon: AppIcons.at.outline,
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
        SleraButton.filled(
          onPressed: _isClaiming ? null : _submitClaim,
          isLoading: _isClaiming,
          label: t.verifyAndClaimRecipe,
          width: double.infinity,
        ),
      ],
    );
  }
}
