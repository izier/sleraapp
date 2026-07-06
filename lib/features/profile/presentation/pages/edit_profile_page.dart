import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../app/router/route_names.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../app/theme/tokens/app_colors.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../core/config/cloud_functions_config.dart';
import '../../../../core/firestore/users_public_sync.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_content_width.dart';
import '../../../../shared/widgets/layout/slera_breakpoints.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../../services/firebase/storage_service.dart';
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

    if (user == null) {
      return Scaffold(
        body: CustomScrollView(
          slivers: [
            SliverAppBar.medium(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              surfaceTintColor: Theme.of(context).colorScheme.surface,
              scrolledUnderElevation: 3.0,
              title: Text(t.editProfile),
            ),
            SliverFillRemaining(
              child: Center(
                child: authState.isLoading
                    ? const AppleLoadingIndicator()
                    : Text(t.notAuthenticated),
              ),
            ),
          ],
        ),
      );
    }

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar.medium(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            surfaceTintColor: Theme.of(context).colorScheme.surface,
            scrolledUnderElevation: 3.0,
            leading: IconButton(
              icon: const Icon(CupertinoIcons.back),
              onPressed: () => context.pop(),
            ),
            title: Text(t.editProfile),
            actions: [
              if (!user.emailVerified)
                TextButton(
                  onPressed: () {
                    ref
                        .read(signInStateProvider.notifier)
                        .sendEmailVerification();
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(t.verificationEmailSent)),
                    );
                  },
                  child: Text(t.verifyEmail),
                ),
              TextButton(
                onPressed: _saving
                    ? null
                    : () => _save(
                        context,
                        user.id,
                        user.username,
                        user.avatarUrl,
                      ),
                child: _saving
                    ? const AppleLoadingIndicator(size: 16)
                    : Text(t.save),
              ),
            ],
          ),
          SliverToBoxAdapter(
            child: AdaptiveContentWidth(
              maxWidth: isBounded ? null : double.infinity,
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
                AppSpacing.huge + MediaQuery.of(context).padding.bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Stack(
                      children: [
                        UserAvatar(
                          url: _localAvatarPath ?? user.avatarUrl,
                          radius: 50,
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: InkWell(
                            onTap: _pickAvatar,
                            child: Container(
                              padding: const EdgeInsets.all(4),
                              decoration: BoxDecoration(
                                color: Theme.of(context).colorScheme.primary,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                CupertinoIcons.camera_fill,
                                size: 16,
                                color: AppColors.textOnPrimary,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  TextField(
                    controller: _displayNameController,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(labelText: t.displayName),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  TextField(
                    controller: _usernameController,
                    textInputAction: TextInputAction.done,
                    autocorrect: false,
                    onChanged: (_) {
                      if (_usernameError != null) {
                        setState(() => _usernameError = null);
                      }
                    },
                    decoration: InputDecoration(
                      labelText: t.username,
                      errorText: _usernameError,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  TextField(
                    controller: _bioController,
                    maxLines: 3,
                    decoration: InputDecoration(
                      labelText: t.bio,
                      hintText: t.tellUsAboutYourself,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  TextField(
                    controller: _locationController,
                    decoration: InputDecoration(
                      labelText: t.location,
                      prefixIcon: const Icon(CupertinoIcons.location),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.base),
                  TextField(
                    controller: _websiteController,
                    decoration: InputDecoration(
                      labelText: t.website,
                      prefixIcon: const Icon(CupertinoIcons.link),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text(
                    t.socialLinks,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  TextField(
                    controller: _instagramController,
                    decoration: const InputDecoration(
                      labelText: 'Instagram',
                      prefixText: '@',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextField(
                    controller: _tiktokController,
                    decoration: const InputDecoration(
                      labelText: 'TikTok',
                      prefixText: '@',
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  TextField(
                    controller: _youtubeController,
                    decoration: const InputDecoration(labelText: 'YouTube'),
                  ),
                  const SizedBox(height: AppSpacing.huge),
                  OutlinedButton(
                    onPressed: () => context.push(RouteNames.forgotPassword),
                    child: Text(t.changePassword),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickAvatar() async {
    final image = await _picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _localAvatarPath = image.path);
    }
  }

  Future<void> _save(
    BuildContext context,
    String uid,
    String currentUsername,
    String? currentAvatarUrl,
  ) async {
    final t = AppLocalizations.of(context)!;
    final messenger = ScaffoldMessenger.of(context);
    var username = UsernamePolicy.normalize(_usernameController.text);
    final displayName = _displayNameController.text.trim();
    final usernameChanged =
        username != UsernamePolicy.normalize(currentUsername);

    if (!UsernamePolicy.isValid(username)) {
      setState(() => _usernameError = t.errorUsernameMinLength);
      return;
    }

    setState(() => _saving = true);
    try {
      if (usernameChanged) {
        username = await _updateUsername(username);
      }

      String? avatarUrl = currentAvatarUrl;
      if (_localAvatarPath != null) {
        avatarUrl = await ref
            .read(storageServiceProvider)
            .uploadAvatar(userId: uid, filePath: _localAvatarPath!);
      }

      final resolvedDisplay = displayName.isEmpty ? username : displayName;
      final bio = _bioController.text.trim();
      final location = _locationController.text.trim();
      final website = _websiteController.text.trim();
      final Map<String, dynamic> socialLinks = {
        if (_instagramController.text.isNotEmpty)
          'instagram': _instagramController.text.trim(),
        if (_tiktokController.text.isNotEmpty)
          'tiktok': _tiktokController.text.trim(),
        if (_youtubeController.text.isNotEmpty)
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
        if (avatarUrl != null) {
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
      messenger.showSnackBar(SnackBar(content: Text(t.profileUpdated)));
      context.pop();
    } on DioException catch (e) {
      if (!mounted) return;
      final statusCode = e.response?.statusCode;
      if (statusCode == 409) {
        setState(() => _usernameError = t.errorUsernameAlreadyUsed);
      } else if (statusCode == 400) {
        setState(() => _usernameError = t.errorUsernameMinLength);
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text(t.errorSomethingWentWrong)),
        );
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text(t.errorSomethingWentWrong)),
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
