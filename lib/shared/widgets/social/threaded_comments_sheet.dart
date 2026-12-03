import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/route_names.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/monetization/ai_credit_policy.dart';
import '../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../features/home/domain/services/user_feed_affinity_service.dart';
import '../../../features/profile/presentation/providers/social_provider.dart';
import '../../../features/recipe/domain/entities/recipe.dart';
import '../../../features/social/presentation/providers/social_actions_provider.dart';
import '../../../features/social/presentation/widgets/recipe_picker_sheet.dart';
import '../../../features/social/presentation/widgets/report_sheet.dart';
import '../../../l10n/app_localizations.dart';
import '../../../services/firebase/storage_service.dart';
import '../../utils/auth_action_guard.dart';
import '../badges/user_tier_badge.dart';
import '../buttons/slera_button.dart';
import '../buttons/slera_icon_button.dart';
import '../feedback/slera_toast.dart';
import '../inputs/app_text_field.dart';
import '../layout/app_empty_state.dart';
import '../layout/slera_card.dart';
import '../loading/loading_widgets.dart';
import '../media/recipe_image.dart';
import '../media/user_avatar.dart';
import '../modals/adaptive_dialog.dart';
import '../modals/app_bottom_sheet.dart';
import '../text/translatable_text_block.dart';

/// YouTube-style threaded comments sheet shared across both Recipes and Posts.
class ThreadedCommentsSheet extends StatefulWidget {
  const ThreadedCommentsSheet({
    super.key,
    required this.targetId,
    required this.collectionName,
  });

  final String targetId;
  final String collectionName;

  static Future<void> showForRecipe(
    BuildContext context, {
    required String recipeId,
  }) {
    return AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.comments,
      scrollable: false,
      useNavbarPadding: false,
      child: ThreadedCommentsSheet(
        targetId: recipeId,
        collectionName: 'recipes',
      ),
    );
  }

  static Future<void> showForPost(
    BuildContext context, {
    required String postId,
  }) {
    return AppBottomSheet.show(
      context: context,
      title: AppLocalizations.of(context)!.comments,
      scrollable: false,
      useNavbarPadding: true,
      child: ThreadedCommentsSheet(
        targetId: postId,
        collectionName: 'posts',
      ),
    );
  }

  static Future<void> showForPlate(
    BuildContext context, {
    required String plateId,
  }) => showForPost(context, postId: plateId);

  @override
  State<ThreadedCommentsSheet> createState() => _ThreadedCommentsSheetState();
}

class _ThreadedCommentsSheetState extends State<ThreadedCommentsSheet> {
  final _controller = TextEditingController();
  final _focusNode = FocusNode();
  final _picker = ImagePicker();
  String? _replyingToId;
  String? _replyingToName;
  String? _replyingToUserId;
  Recipe? _attachedRecipe;
  String? _attachedPhotoPath;
  bool _isSubmitting = false;

  Future<void> _pickRecipeAttachment() async {
    final picked = await RecipePickerSheet.show(
      context,
      selectedRecipeId: _attachedRecipe?.id,
    );
    if (picked == null || !mounted) return;
    setState(() {
      _attachedRecipe = picked;
      _attachedPhotoPath = null;
    });
  }

  Future<void> _pickPhotoAttachment() async {
    final t = AppLocalizations.of(context)!;
    final source = await AppBottomSheet.showImageSourcePicker(
      context,
      title: t.commentAttachPhoto,
    );
    if (source == null || !mounted) return;
    final picked = await _picker.pickImage(source: source, imageQuality: 85);
    if (picked == null || !mounted) return;
    setState(() {
      _attachedPhotoPath = picked.path;
      _attachedRecipe = null;
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final theme = Theme.of(context);

    return Consumer(
      builder: (context, ref, _) {
        final commentsAsync = ref.watch(
          threadCommentsProvider((
            collectionName: widget.collectionName,
            docId: widget.targetId,
          )),
        );

        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: commentsAsync.when(
                data: (comments) => comments.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.xl,
                        ),
                        child: Center(
                          child: AppEmptyState(
                            svgAsset: SleraIcons.chat_bubble,
                            title: t.noCommentsYet,
                            message: t.startConversationAboutRecipe,
                            compact: true,
                          ),
                        ),
                      )
                    : (() {
                        final useBoundedViewport = comments.length > 5;
                        final listView = ListView.separated(
                          physics: const BouncingScrollPhysics(
                            parent: AlwaysScrollableScrollPhysics(),
                          ),
                          shrinkWrap: !useBoundedViewport,
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          itemCount: comments.length,
                          separatorBuilder: (_, _) => Divider(
                            height: 1,
                            color: theme.colorScheme.outlineVariant.withValues(
                              alpha: 0.3,
                            ),
                          ),
                          itemBuilder: (context, index) {
                            return _ThreadedCommentItem(
                              comment: comments[index],
                              targetId: widget.targetId,
                              collectionName: widget.collectionName,
                              onReply: (id, name, userId) {
                                setState(() {
                                  _replyingToId = id;
                                  _replyingToName = name;
                                  _replyingToUserId = userId;
                                });
                                _focusNode.requestFocus();
                              },
                            );
                          },
                        );
                        if (!useBoundedViewport) return listView;
                        return SizedBox(
                          height: MediaQuery.sizeOf(context).height * 0.55,
                          child: listView,
                        );
                      })(),
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: AppSpacing.xl),
                  child: Center(child: AppleLoadingIndicator()),
                ),
                error: (e, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
                  child: Center(
                    child: Text(e.toString(), style: AppTypography.subheadline),
                  ),
                ),
              ),
            ),
            if (_replyingToName != null)
              Container(
                margin: const EdgeInsets.only(top: AppSpacing.xs),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest.withValues(
                    alpha: 0.5,
                  ),
                  borderRadius: AppRadius.smRadius,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        t.replyingTo(_replyingToName!),
                        style: AppTypography.footnote,
                      ),
                    ),
                    SleraIconButton.ghost(
                      appIcon: AppIcons.close,
                      size: SleraIconButtonSize.small,
                      onPressed: () => setState(() {
                        _replyingToId = null;
                        _replyingToName = null;
                        _replyingToUserId = null;
                      }),
                    ),
                  ],
                ),
              ),
            Divider(
              height: 1,
              color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
            ),
            if (_attachedRecipe != null || _attachedPhotoPath != null)
              Container(
                margin: const EdgeInsets.only(top: AppSpacing.xs),
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppThemeExtension.of(context).surfaceAltColor,
                  borderRadius: AppRadius.smRadius,
                  border: Border.all(
                    color: AppThemeExtension.of(context).borderHairline,
                  ),
                ),
                child: Row(
                  children: [
                    if (_attachedRecipe != null) ...[
                      AppIcon(
                        AppIcons.recipes,
                        size: AppIconSize.inline,
                        color: AppThemeExtension.of(context).primaryText,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          _attachedRecipe!.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTypography.footnoteEmphasized,
                        ),
                      ),
                    ] else if (_attachedPhotoPath != null) ...[
                      RecipeImage(
                        url: _attachedPhotoPath,
                        width: 40,
                        height: 40,
                        borderRadius: AppRadius.xsRadius,
                      ),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          t.commentAttachPhoto,
                          style: AppTypography.footnote,
                        ),
                      ),
                    ],
                    SleraIconButton.ghost(
                      appIcon: AppIcons.close,
                      size: SleraIconButtonSize.small,
                      onPressed: _isSubmitting
                          ? null
                          : () => setState(() {
                              _attachedRecipe = null;
                              _attachedPhotoPath = null;
                            }),
                    ),
                  ],
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.sm),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  SleraIconButton.ghost(
                    appIcon: AppIcons.recipes,
                    size: SleraIconButtonSize.medium,
                    tooltip: t.commentAttachRecipe,
                    onPressed: _isSubmitting ? null : _pickRecipeAttachment,
                  ),
                  SleraIconButton.ghost(
                    appIcon: AppIcons.camera,
                    size: SleraIconButtonSize.medium,
                    tooltip: t.commentAttachPhoto,
                    onPressed: _isSubmitting ? null : _pickPhotoAttachment,
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  Expanded(
                    child: AppTextField(
                      controller: _controller,
                      focusNode: _focusNode,
                      hintText: t.addAComment,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  SleraIconButton.tonal(
                    appIcon: AppIcons.send,
                    size: SleraIconButtonSize.medium,
                    onPressed: _isSubmitting
                        ? null
                        : () async {
                            if (!requireSignedInUser(context, ref)) return;
                            final rawText = _controller.text.trim();
                            final hasAttachment =
                                _attachedRecipe != null ||
                                _attachedPhotoPath != null;
                            if (rawText.isEmpty && !hasAttachment) return;

                            var text = rawText;
                            if (text.isNotEmpty &&
                                _replyingToUserId != null &&
                                _replyingToName != null &&
                                _replyingToName!.isNotEmpty) {
                              text = '@$_replyingToName $text';
                            }

                            final pId = _replyingToId;
                            final recipeAtt = _attachedRecipe;
                            final photoPath = _attachedPhotoPath;

                            setState(() => _isSubmitting = true);
                            try {
                              String? uploadedPhotoUrl;
                              if (photoPath != null) {
                                final user = ref.read(authStateProvider).value;
                                if (user != null) {
                                  uploadedPhotoUrl = await ref
                                      .read(storageServiceProvider)
                                      .uploadRecipeImage(
                                        userId: user.id,
                                        filePath: photoPath,
                                        isPublic: true,
                                      );
                                }
                              }

                              final cleanRecipeId = recipeAtt?.id.contains('_var_') == true
                                  ? recipeAtt!.id.split('_var_').first
                                  : recipeAtt?.id;
                              final recipeImg = recipeAtt == null
                                  ? null
                                  : (recipeAtt.mainImageUrl ??
                                        recipeAtt.thumbnailUrl ??
                                        (recipeAtt.imageUrls.isNotEmpty
                                            ? recipeAtt.imageUrls.first
                                            : null));

                              await ref
                                  .read(socialActionsProvider.notifier)
                                  .postComment(
                                    widget.targetId,
                                    text,
                                    parentId: pId,
                                    collectionName: widget.collectionName,
                                    attachedRecipeId: cleanRecipeId,
                                    attachedRecipeTitle: recipeAtt?.title,
                                    attachedRecipeImageUrl: recipeImg,
                                    photoUrl: uploadedPhotoUrl,
                                  );

                              await ref
                                  .read(userFeedAffinityServiceProvider)
                                  .recordTokenInteraction(
                                    tokens: [
                                      if (recipeAtt != null) ...recipeAtt.tags,
                                    ],
                                    weight: 4.0,
                                    isRecipe: widget.collectionName == 'recipes',
                                  );

                              if (mounted) {
                                _controller.clear();
                                setState(() {
                                  _replyingToId = null;
                                  _replyingToName = null;
                                  _replyingToUserId = null;
                                  _attachedRecipe = null;
                                  _attachedPhotoPath = null;
                                });
                              }
                            } catch (e) {
                              if (context.mounted) {
                                SleraToast.error(
                                  context,
                                  t.errorSomethingWentWrong,
                                );
                              }
                            } finally {
                              if (mounted) setState(() => _isSubmitting = false);
                            }
                          },
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ThreadedCommentItem extends ConsumerStatefulWidget {
  const _ThreadedCommentItem({
    required this.comment,
    required this.targetId,
    required this.collectionName,
    required this.onReply,
    this.isReply = false,
    this.isLastBranch = false,
  });

  final RecipeComment comment;
  final String targetId;
  final String collectionName;
  final void Function(String id, String name, String userId) onReply;
  final bool isReply;
  final bool isLastBranch;

  @override
  ConsumerState<_ThreadedCommentItem> createState() =>
      _ThreadedCommentItemState();
}

class _ThreadedCommentItemState extends ConsumerState<_ThreadedCommentItem> {
  static const double _parentAvatarRadius = 18.0;
  static const double _replyAvatarRadius = 13.0;
  static const double _replyIndent = 44.0;
  static const double _spineX = _parentAvatarRadius;

  bool _showReplies = false;
  bool? _isLikedOptimistic;
  int? _likesCountOptimistic;
  bool _isEditing = false;
  late final TextEditingController _editController;

  @override
  void initState() {
    super.initState();
    _editController = TextEditingController(text: widget.comment.text);
  }

  @override
  void dispose() {
    _editController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);
    final social = ref.read(socialActionsProvider.notifier);
    final profileAsync = ref.watch(userProfileProvider(widget.comment.userId));
    final commenterTier =
        profileAsync.value?.subscriptionTier ?? SubscriptionTier.free;

    final isLiked = _isLikedOptimistic ?? widget.comment.isLikedByMe;
    final likesCount = _likesCountOptimistic ?? widget.comment.likesCount;

    final repliesAsync = _showReplies && !widget.isReply
        ? ref.watch(
            threadRepliesProvider((
              collectionName: widget.collectionName,
              docId: widget.targetId,
              commentId: widget.comment.id,
            )),
          )
        : const AsyncValue<List<RecipeComment>>.data([]);

    final hasCollapsedReplies = !widget.isReply &&
        !_showReplies &&
        widget.comment.replyCount > 0;
    final hasExpandedReplies = !widget.isReply && _showReplies;
    final connectorColor = ext.borderHairline;

    final rowContent = Padding(
      padding: EdgeInsets.only(
        top: widget.isReply ? AppSpacing.sm : AppSpacing.md,
        bottom: AppSpacing.xs,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              Navigator.pop(context);
              context.push(
                RouteNames.userProfilePath(widget.comment.userId),
              );
            },
            customBorder: const CircleBorder(),
            child: UserAvatar(
              url: profileAsync.value?.avatarUrl ?? widget.comment.avatarUrl,
              radius: widget.isReply
                  ? _replyAvatarRadius
                  : _parentAvatarRadius,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Flexible(
                            child: InkWell(
                              onTap: () {
                                Navigator.pop(context);
                                context.push(
                                  RouteNames.userProfilePath(
                                    widget.comment.userId,
                                  ),
                                );
                              },
                              child: Text(
                                profileAsync.value != null
                                    ? '@${profileAsync.value!.username}'
                                    : (widget.comment.username.isNotEmpty
                                          ? '@${widget.comment.username}'
                                          : widget.comment.displayName),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style:
                                    (widget.isReply
                                            ? AppTypography.caption1Emphasized
                                            : AppTypography
                                                  .footnoteEmphasized)
                                        .copyWith(color: ext.primaryText),
                              ),
                            ),
                          ),
                          if (commenterTier != SubscriptionTier.free) ...[
                            const SizedBox(width: AppSpacing.xs),
                            UserTierBadge(tier: commenterTier, size: 14),
                          ],
                          const SizedBox(width: AppSpacing.xs),
                          Text(
                            '· ${_formatCommentTime(widget.comment.createdAt)}',
                            style: AppTypography.labelSmall.copyWith(
                              color: ext.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: AppSpacing.xs),
                    _CommentMenuButton(
                      comment: widget.comment,
                      targetId: widget.targetId,
                      collectionName: widget.collectionName,
                      onEdit: () => setState(() => _isEditing = true),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.xs),
                if (_isEditing)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AppTextField(
                        controller: _editController,
                        maxLines: 3,
                        autofocus: true,
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          SleraButton.ghost(
                            size: SleraButtonSize.small,
                            onPressed: () => setState(() {
                              _isEditing = false;
                              _editController.text = widget.comment.text;
                            }),
                            label: t.cancel,
                          ),
                          SleraButton.ghost(
                            size: SleraButtonSize.small,
                            onPressed: () async {
                              final newText = _editController.text.trim();
                              if (newText.isNotEmpty &&
                                  newText != widget.comment.text) {
                                await social.editComment(
                                  widget.targetId,
                                  widget.comment.id,
                                  newText,
                                  parentId: widget.comment.parentId,
                                  collectionName: widget.collectionName,
                                );
                              }
                              if (mounted) setState(() => _isEditing = false);
                            },
                            label: t.save,
                          ),
                        ],
                      ),
                    ],
                  )
                else if (widget.comment.text.trim().isNotEmpty)
                  TranslatableTextBlock(
                    text: widget.comment.text,
                    maxLines: 4,
                    compact: true,
                    style:
                        (widget.isReply
                                ? AppTypography.footnote
                                : AppTypography.subheadline)
                            .copyWith(
                              color: ext.textPrimary,
                              height: 1.35,
                            ),
                  ),
                if (widget.comment.hasAttachedRecipe) ...[
                  const SizedBox(height: AppSpacing.xs),
                  _CommentAttachedRecipeCard(
                    recipeId: widget.comment.attachedRecipeId!,
                    title: widget.comment.attachedRecipeTitle ?? t.recipe,
                    imageUrl: widget.comment.attachedRecipeImageUrl,
                  ),
                ],
                if (widget.comment.hasPhoto) ...[
                  const SizedBox(height: AppSpacing.xs),
                  ClipRRect(
                    borderRadius: AppRadius.mdRadius,
                    child: RecipeImage(
                      url: widget.comment.photoUrl!,
                      width: 168,
                      height: 120,
                      borderRadius: AppRadius.mdRadius,
                      enableFullscreen: true,
                      galleryUrls: [widget.comment.photoUrl!],
                    ),
                  ),
                ],
                const SizedBox(height: AppSpacing.xs),
                Row(
                  children: [
                    _CommentActionButton(
                      svgAsset: isLiked
                          ? SleraIcons.heartFill
                          : SleraIcons.heart,
                      label: likesCount > 0 ? '$likesCount' : t.like,
                      color: isLiked ? ext.errorText : null,
                      onTap: () {
                        if (!requireSignedInUser(context, ref)) return;
                        setState(() {
                          _isLikedOptimistic = !isLiked;
                          _likesCountOptimistic =
                              math.max(0, likesCount + (isLiked ? -1 : 1));
                        });
                        social.toggleCommentLike(
                          widget.targetId,
                          widget.comment.id,
                          isLiked,
                          parentId: widget.comment.parentId,
                          collectionName: widget.collectionName,
                        );
                      },
                    ),
                    const SizedBox(width: AppSpacing.md),
                    _CommentActionButton(
                      svgAsset: SleraIcons.reply,
                      label: t.reply,
                      onTap: () {
                        if (!requireSignedInUser(context, ref)) return;
                        final handleOrName =
                            profileAsync.value?.username.isNotEmpty == true
                            ? profileAsync.value!.username
                            : (widget.comment.username.isNotEmpty
                                  ? widget.comment.username
                                  : widget.comment.displayName);
                        widget.onReply(
                          widget.comment.parentId ?? widget.comment.id,
                          handleOrName,
                          widget.comment.userId,
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );

    if (widget.isReply) {
      return Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _ThreadBranchPainter(
                spineX: _spineX,
                branchEndX: _replyIndent - 4,
                branchY: AppSpacing.sm + _replyAvatarRadius,
                continueDown: !widget.isLastBranch,
                color: connectorColor,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(left: _replyIndent),
            child: rowContent,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Stack(
          children: [
            if (hasCollapsedReplies || hasExpandedReplies)
              Positioned.fill(
                child: CustomPaint(
                  painter: _ParentAvatarTrunkPainter(
                    spineX: _spineX,
                    startY: AppSpacing.md + (_parentAvatarRadius * 2) + 2,
                    color: connectorColor,
                  ),
                ),
              ),
            rowContent,
          ],
        ),
        if (hasCollapsedReplies)
          _ThreadToggleBranch(
            spineX: _spineX,
            indent: _replyIndent,
            color: connectorColor,
            label: t.viewRepliesCount(widget.comment.replyCount),
            icon: AppIcons.chevronDown,
            onTap: () => setState(() => _showReplies = true),
          ),
        if (hasExpandedReplies) ...[
          repliesAsync.when(
            data: (replies) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final r in replies)
                  _ThreadedCommentItem(
                    comment: r,
                    targetId: widget.targetId,
                    collectionName: widget.collectionName,
                    onReply: widget.onReply,
                    isReply: true,
                    isLastBranch: false,
                  ),
                _ThreadToggleBranch(
                  spineX: _spineX,
                  indent: _replyIndent,
                  color: connectorColor,
                  label: t.hideReplies,
                  icon: AppIcons.chevronUp,
                  onTap: () => setState(() => _showReplies = false),
                ),
              ],
            ),
            loading: () => const Padding(
              padding: EdgeInsets.only(left: _replyIndent, bottom: AppSpacing.sm),
              child: AppleSmallLoadingIndicator(),
            ),
            error: (_, _) => const SizedBox.shrink(),
          ),
        ],
      ],
    );
  }

  String _formatCommentTime(DateTime time) {
    final now = DateTime.now();
    final diff = now.difference(time);
    if (diff.inSeconds < 30) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m';
    if (diff.inHours < 24) return '${diff.inHours}h';
    if (diff.inDays < 7) return '${diff.inDays}d';
    return '${time.day}/${time.month}/${time.year.toString().substring(2)}';
  }
}

class _ThreadToggleBranch extends StatelessWidget {
  const _ThreadToggleBranch({
    required this.spineX,
    required this.indent,
    required this.color,
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final double spineX;
  final double indent;
  final Color color;
  final String label;
  final AppIconPair icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return Stack(
      children: [
        Positioned.fill(
          child: CustomPaint(
            painter: _ThreadBranchPainter(
              spineX: spineX,
              branchEndX: indent - 6,
              branchY: 16.0,
              continueDown: false,
              color: color,
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.only(left: indent, bottom: AppSpacing.sm),
          child: InkWell(
            borderRadius: AppRadius.smRadius,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: 6,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    label,
                    style: AppTypography.caption1Emphasized.copyWith(
                      color: ext.primaryText,
                    ),
                  ),
                  const SizedBox(width: AppSpacing.xs),
                  AppIcon(
                    icon,
                    size: AppIconSize.xs,
                    color: ext.primaryText,
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ParentAvatarTrunkPainter extends CustomPainter {
  const _ParentAvatarTrunkPainter({
    required this.spineX,
    required this.startY,
    required this.color,
  });

  final double spineX;
  final double startY;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (startY >= size.height) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(spineX, startY), Offset(spineX, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant _ParentAvatarTrunkPainter oldDelegate) =>
      spineX != oldDelegate.spineX ||
      startY != oldDelegate.startY ||
      color != oldDelegate.color;
}

class _ThreadBranchPainter extends CustomPainter {
  const _ThreadBranchPainter({
    required this.spineX,
    required this.branchEndX,
    required this.branchY,
    required this.continueDown,
    required this.color,
  });

  final double spineX;
  final double branchEndX;
  final double branchY;
  final bool continueDown;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const curveRadius = 10.0;
    final y = branchY.clamp(curveRadius, size.height);
    final curveStartY = math.max(0.0, y - curveRadius);

    final path = Path()
      ..moveTo(spineX, 0)
      ..lineTo(spineX, curveStartY)
      ..quadraticBezierTo(spineX, y, spineX + curveRadius, y)
      ..lineTo(branchEndX, y);
    canvas.drawPath(path, paint);

    if (continueDown) {
      canvas.drawLine(Offset(spineX, curveStartY), Offset(spineX, size.height), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ThreadBranchPainter oldDelegate) =>
      spineX != oldDelegate.spineX ||
      branchEndX != oldDelegate.branchEndX ||
      branchY != oldDelegate.branchY ||
      continueDown != oldDelegate.continueDown ||
      color != oldDelegate.color;
}

class _CommentMenuButton extends ConsumerWidget {
  const _CommentMenuButton({
    required this.comment,
    required this.targetId,
    required this.collectionName,
    required this.onEdit,
  });

  final RecipeComment comment;
  final String targetId;
  final String collectionName;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUserId = ref.watch(currentUserIdProvider);
    final isOwner = currentUserId == comment.userId;
    final social = ref.read(socialActionsProvider.notifier);

    return SleraIconButton.ghost(
      appIcon: AppIcons.more,
      size: SleraIconButtonSize.small,
      tooltip: AppLocalizations.of(context)!.menu,
      onPressed: () {
        final t = AppLocalizations.of(context)!;
        AppBottomSheet.showActionMenu(
          context: context,
          items: [
            if (isOwner) ...[
              SleraActionSheetItem(
                title: t.edit,
                appIcon: AppIcons.edit,
                onTap: () {
                  if (!requireSignedInUser(context, ref)) return;
                  onEdit();
                },
              ),
              SleraActionSheetItem(
                title: t.delete,
                appIcon: AppIcons.delete,
                destructive: true,
                onTap: () async {
                  if (!requireSignedInUser(context, ref)) return;
                  final confirmed = await AdaptiveDialog.showConfirmation(
                    context: context,
                    title: t.deleteComment,
                    message: t.deleteCommentConfirmation,
                    confirmText: t.delete,
                    isDestructive: true,
                  );
                  if (confirmed == true) {
                    await social.deleteComment(
                      targetId,
                      comment.id,
                      parentId: comment.parentId,
                      collectionName: collectionName,
                    );
                  }
                },
              ),
            ] else ...[
              SleraActionSheetItem(
                title: t.reportContent,
                svgAsset: SleraIcons.flag,
                onTap: () {
                  if (!requireSignedInUser(context, ref)) return;
                  ReportSheet.show(
                    context: context,
                    contentId: comment.id,
                    contentType: 'comment',
                  );
                },
              ),
              SleraActionSheetItem(
                title: t.blockUser,
                svgAsset: SleraIcons.person_badge_minus,
                destructive: true,
                onTap: () async {
                  if (!requireSignedInUser(context, ref)) return;
                  await social.blockUser(comment.userId);
                  if (context.mounted) {
                    SleraToast.info(
                      context,
                      t.userBlocked,
                      actionLabel: t.blockedUsers,
                      openRoute: RouteNames.blockedUsers,
                    );
                  }
                },
              ),
            ],
          ],
        );
      },
    );
  }
}

class _CommentActionButton extends StatelessWidget {
  const _CommentActionButton({
    required this.svgAsset,
    required this.label,
    this.color,
    required this.onTap,
  });

  final String svgAsset;
  final String label;
  final Color? color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: AppRadius.smRadius,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.xs,
          vertical: AppSpacing.xs,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon.svg(
              svgAsset,
              size: AppIconSize.xs,
              color: color ?? ext.textSecondary,
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(
              label,
              style: AppTypography.labelSmall.copyWith(
                color: color ?? ext.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CommentAttachedRecipeCard extends StatelessWidget {
  const _CommentAttachedRecipeCard({
    required this.recipeId,
    required this.title,
    this.imageUrl,
  });

  final String recipeId;
  final String title;
  final String? imageUrl;

  @override
  Widget build(BuildContext context) {
    final ext = AppThemeExtension.of(context);
    final t = AppLocalizations.of(context)!;

    return SleraCard.outlined(
      padding: const EdgeInsets.all(AppSpacing.xs6),
      onTap: () {
        Navigator.pop(context);
        context.push(RouteNames.recipeDetailPath(recipeId));
      },
      child: Row(
        children: [
          if (imageUrl != null && imageUrl!.isNotEmpty)
            RecipeImage(
              url: imageUrl,
              width: 44,
              height: 44,
              borderRadius: AppRadius.smRadius,
            )
          else
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: ext.tonalBg,
                borderRadius: AppRadius.smRadius,
              ),
              child: Center(
                child: AppIcon(
                  AppIcons.recipes,
                  size: AppIconSize.control,
                  color: ext.primaryText,
                ),
              ),
            ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.footnoteEmphasized.copyWith(
                    color: ext.textPrimary,
                  ),
                ),
                Text(
                  t.recipe,
                  style: AppTypography.caption2.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          AppIcon(
            AppIcons.arrowRight,
            size: AppIconSize.inline,
            color: ext.textTertiary,
          ),
        ],
      ),
    );
  }
}
