import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../shared/widgets/ds/slera_page_header.dart';
import '../../../../app/router/route_names.dart';
import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_icons.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../core/config/cloud_functions_config.dart';
import '../../../../core/firestore/users_public_sync.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../services/firebase/storage_service.dart';
import '../../../../shared/widgets/buttons/slera_button.dart';
import '../../../../shared/widgets/feedback/slera_toast.dart';
import '../../../../shared/widgets/inputs/app_text_field.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/app_empty_state.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../shared/widgets/modals/app_bottom_sheet.dart';
import '../../../../shared/widgets/navigation/slera_back_button.dart';
import '../../../auth/domain/services/username_policy.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

bool editProfileUsesBoundedContentForWidth(double width) {
  return SleraBreakpoints.classifyWidth(width).isMediumUp;
}

class EditProfilePage extends ConsumerStatefulWidget {
  const EditProfilePage({super.key});

  @override
  ConsumerState<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends ConsumerState<EditProfilePage> {
  final _usernameController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _bioController = TextEditingController();
  final _locationController = TextEditingController();
  final _websiteController = TextEditingController();
  final _instagramController = TextEditingController();
  final _tiktokController = TextEditingController();
  final _youtubeController = TextEditingController();

  final _picker = ImagePicker();
  String? _localAvatarPath;
  var _removeAvatar = false;

  String? _usernameError;
  var _saving = false;
  var _seededFields = false;

  @override
  void dispose() {
    _usernameController.dispose();
    _displayNameController.dispose();
    _bioController.dispose();
    _locationController.dispose();
    _websiteController.dispose();
    _instagramController.dispose();
    _tiktokController.dispose();
    _youtubeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isBounded = editProfileUsesBoundedContentForWidth(width);
    final t = AppLocalizations.of(context)!;
    final authState = ref.watch(authStateProvider);
    final user = authState.value;

    if (!_seededFields && user != null) {
      _seededFields = true;
      _usernameController.text = user.username;
      _displayNameController.text = user.displayName.isNotEmpty
          ? user.displayName
          : user.username;
      _bioController.text = user.bio ?? '';
      _locationController.text = user.location ?? '';
      _websiteController.text = user.website ?? '';
      _instagramController.text = user.socialLinks['instagram'] ?? '';
      _tiktokController.text = user.socialLinks['tiktok'] ?? '';
      _youtubeController.text = user.socialLinks['youtube'] ?? '';
    }

    final ext = AppThemeExtension.of(context);

    if (user == null) {
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SleraSliverAppBar(
              leading: const SleraBackButton(),
              title: t.editProfile,
            ),
            SliverFillRemaining(
              child: Center(
                child: authState.isLoading
                    ? const AppleLoadingIndicator()
                    : AppEmptyState.empty(
                        isFullPage: true,
                        iconPair: AppIcons.profile,
                        title: t.notAuthenticated,
                      ),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SleraSliverAppBar(
            leading: const SleraBackButton(),
            title: t.editProfile,
            actions: [
              if (!user.isGuest && !user.emailVerified && isBounded)
                SleraButton.ghost(
                  label: t.verifyEmail,
                  size: SleraButtonSize.small,
                  onPressed: () {
                    ref
                        .read(signInStateProvider.notifier)
                        .sendEmailVerification();
                    SleraToast.info(context, t.verificationEmailSent);
                  },
                ),
              SleraButton.ghost(
                label: t.save,
                size: SleraButtonSize.small,
                isLoading: _saving,
                onPressed: _saving
                    ? null
                    : () => _save(
                        context,
                        user.id,
                        user.username,
                        user.avatarUrl,
                      ),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: AdaptiveContentWidth(
              maxWidth: isBounded ? 680 : double.infinity,
              padding: EdgeInsets.fromLTRB(
                SleraBreakpoints.contentSidePaddingForWidth(
                  MediaQuery.sizeOf(context).width,
                  compactPadding: AppSpacing.groupedPadding,
                ),
                AppSpacing.base,
                SleraBreakpoints.contentSidePaddingForWidth(
                  MediaQuery.sizeOf(context).width,
                  compactPadding: AppSpacing.groupedPadding,
                ),
                AppSpacing.huge + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!user.isGuest && !user.emailVerified && !isBounded) ...[
                    SleraCard.tonal(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.sm,
                      ),
                      child: LayoutBuilder(
                        builder: (context, constraints) {
                          final isCompactBanner =
                              constraints.hasBoundedWidth &&
                              constraints.maxWidth < 300;
                          final verifyButton = SleraButton.ghost(
                            label: t.verifyEmail,
                            size: SleraButtonSize.small,
                            onPressed: () {
                              ref
                                  .read(signInStateProvider.notifier)
                                  .sendEmailVerification();
                              SleraToast.info(context, t.verificationEmailSent);
                            },
                          );
                          final emailRow = Row(
                            children: [
                              AppIcon(
                                AppIcons.warning,
                                size: AppIconSize.control,
                                color: ext.warningText,
                              ),
                              const SizedBox(width: AppSpacing.sm),
                              Expanded(
                                child: Text(
                                  user.email,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppTypography.footnote.copyWith(
                                    color: ext.textPrimary,
                                  ),
                                ),
                              ),
                              if (!isCompactBanner) ...[
                                const SizedBox(width: AppSpacing.xs),
                                verifyButton,
                              ],
                            ],
                          );

                          if (!isCompactBanner) return emailRow;

                          return Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              emailRow,
                              const SizedBox(height: AppSpacing.xs),
                              Align(
                                alignment: Alignment.centerRight,
                                child: verifyButton,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                  ],
                  Center(
                    child: Stack(
                      children: [
                        UserAvatar(
                          url: _removeAvatar
                              ? null
                              : (_localAvatarPath ?? user.avatarUrl),
                          radius: 50,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Material(
                            color: AppColors.primary,
                            shape: CircleBorder(
                              side: BorderSide(color: ext.bgColor, width: 2.5),
                            ),
                            child: InkWell(
                              onTap: () => _pickAvatar(user.avatarUrl),
                              customBorder: const CircleBorder(),
                              child: const SizedBox(
                                width: AppSpacing.xxl,
                                height: AppSpacing.xxl,
                                child: Center(
                                  child: AppIcon(
                                    AppIcons.camera,
                                    selected: true,
                                    size: AppIconSize.inline,
                                    color: AppColors.textOnPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  AppTextField(
                    controller: _displayNameController,
                    textInputAction: TextInputAction.next,
                    labelText: t.displayName,
                  ),
                  const SizedBox(height: AppSpacing.base),
                  AppTextField(
                    controller: _usernameController,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    onChanged: (_) {
                      if (_usernameError != null) {
                        setState(() => _usernameError = null);
                      }
                    },
                    labelText: t.username,
                    errorText: _usernameError,
                  ),
                  const SizedBox(height: AppSpacing.base),
                  AppTextField(
                    controller: _bioController,
                    maxLines: 3,
                    labelText: t.bio,
                    hintText: t.tellUsAboutYourself,
                  ),
                  const SizedBox(height: AppSpacing.base),
                  AppTextField(
                    controller: _locationController,
                    labelText: t.location,
                    prefixAppIcon: AppIcons.location,
                  ),
                  const SizedBox(height: AppSpacing.base),
                  AppTextField(
                    controller: _websiteController,
                    labelText: t.website,
                    prefixAppIcon: AppIcons.link,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    t.socialLinks,
                    style: AppTypography.subheadlineEmphasized.copyWith(
                      color: ext.textPrimary,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextField(
                    controller: _instagramController,
                    labelText: 'Instagram',
                    prefixText: '@',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextField(
                    controller: _tiktokController,
                    labelText: 'TikTok',
                    prefixText: '@',
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  AppTextField(
                    controller: _youtubeController,
                    labelText: 'YouTube',
                  ),
                  if (!user.isGuest) ...[
                    const SizedBox(height: AppSpacing.huge),
                    SleraButton.outlined(
                      label: t.changePassword,
                      onPressed: () => context.push(RouteNames.forgotPassword),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAvatar(String? currentAvatarUrl) async {
    final t = AppLocalizations.of(context)!;
    final canRemove =
        _localAvatarPath != null ||
        (!_removeAvatar &&
            currentAvatarUrl != null &&
            currentAvatarUrl.isNotEmpty);
    final source = await AppBottomSheet.showImageSourcePicker(
      context,
      title: t.editProfile,
      onRemove: canRemove
          ? () {
              setState(() {
                _localAvatarPath = null;
                _removeAvatar = true;
              });
            }
          : null,
    );
    if (source == null || !mounted) return;
    try {
      final image = await _picker.pickImage(source: source);
      if (image != null && mounted) {
        setState(() {
          _localAvatarPath = image.path;
          _removeAvatar = false;
        });
      }
    } catch (_) {
      if (mounted) {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    }
  }

  String? _normalizeWebsiteUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final lower = trimmed.toLowerCase();
    if (lower.startsWith('javascript:') ||
        lower.startsWith('data:') ||
        lower.startsWith('file:') ||
        lower.startsWith('vbscript:')) {
      return null;
    }
    final candidate = trimmed.contains('://') ? trimmed : 'https://$trimmed';
    final uri = Uri.tryParse(candidate);
    if (uri == null ||
        (uri.scheme != 'http' && uri.scheme != 'https') ||
        uri.host.isEmpty) {
      return null;
    }
    return uri.toString();
  }

  Future<void> _save(
    BuildContext context,
    String uid,
    String currentUsername,
    String? currentAvatarUrl,
  ) async {
    final t = AppLocalizations.of(context)!;
    var username = UsernamePolicy.normalize(_usernameController.text);
    final displayName = _displayNameController.text.trim();
    final usernameChanged =
        username != UsernamePolicy.normalize(currentUsername);

    if (!UsernamePolicy.isValid(username)) {
      setState(() => _usernameError = t.errorUsernameMinLength);
      return;
    }

    final normalizedWebsite = _normalizeWebsiteUrl(_websiteController.text);
    if (normalizedWebsite == null) {
      SleraToast.error(context, t.errorSomethingWentWrong);
      return;
    }

    setState(() => _saving = true);
    try {
      if (usernameChanged) {
        username = await _updateUsername(username);
      }

      String? avatarUrl = _removeAvatar ? null : currentAvatarUrl;
      if (_localAvatarPath != null) {
        avatarUrl = await ref
            .read(storageServiceProvider)
            .uploadAvatar(userId: uid, filePath: _localAvatarPath!);
      }

      final resolvedDisplay = displayName.isEmpty ? username : displayName;
      final bio = _bioController.text.trim();
      final location = _locationController.text.trim();
      final website = normalizedWebsite;
      final Map<String, dynamic> socialLinks = {
        if (_instagramController.text.trim().isNotEmpty)
          'instagram': _instagramController.text.trim(),
        if (_tiktokController.text.trim().isNotEmpty)
          'tiktok': _tiktokController.text.trim(),
        if (_youtubeController.text.trim().isNotEmpty)
          'youtube': _youtubeController.text.trim(),
      };

      final updateMap = {
        'displayName': resolvedDisplay,
        'avatarUrl': avatarUrl,
        'bio': bio,
        'location': location,
        'website': website,
        'socialLinks': socialLinks,
        'updatedAt': FieldValue.serverTimestamp(),
      };

      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .update(updateMap);

      final authUser = FirebaseAuth.instance.currentUser;
      if (authUser != null) {
        await authUser.updateDisplayName(resolvedDisplay);
        if (avatarUrl != null || _removeAvatar) {
          await authUser.updatePhotoURL(avatarUrl);
        }
      }

      await UsersPublicSync.mergeFields(
        uid: uid,
        username: username,
        displayName: resolvedDisplay,
        avatarUrl: avatarUrl,
        bio: bio,
        location: location,
        website: website,
        socialLinks: socialLinks,
      );

      await ref.read(authStateProvider.notifier).refreshProfile();

      if (!context.mounted) return;
      SleraToast.success(context, t.profileUpdated);
      context.pop();
    } on DioException catch (e) {
      if (!context.mounted) return;
      final statusCode = e.response?.statusCode;
      if (statusCode == 409) {
        setState(() => _usernameError = t.errorUsernameAlreadyUsed);
      } else if (statusCode == 400) {
        setState(() => _usernameError = t.errorUsernameMinLength);
      } else {
        SleraToast.error(context, t.errorSomethingWentWrong);
      }
    } catch (e) {
      if (context.mounted) {
        SleraToast.error(
          context,
          e is FirebaseException && e.message != null && e.message!.isNotEmpty
              ? e.message!
              : t.errorSomethingWentWrong,
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<String> _updateUsername(String username) async {
    final authUser = FirebaseAuth.instance.currentUser;
    final idToken = await authUser?.getIdToken();
    if (idToken == null || idToken.isEmpty) {
      throw StateError('Missing auth token.');
    }

    final appCheckToken = await FirebaseAppCheck.instance.getToken();
    final response = await Dio().post<Map<String, dynamic>>(
      CloudFunctionsConfig.endpoint('updateusername'),
      data: {'username': username},
      options: Options(
        headers: {
          'Authorization': 'Bearer $idToken',
          'Content-Type': 'application/json',
          if (appCheckToken != null && appCheckToken.isNotEmpty)
            'X-Firebase-AppCheck': appCheckToken,
        },
      ),
    );

    return UsernamePolicy.normalize(
      response.data?['username']?.toString() ?? username,
    );
  }
}
