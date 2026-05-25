import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/adaptive_app_bar.dart';
import '../../../../shared/widgets/layout/app_scaffold.dart';
import '../../../../shared/widgets/loading/loading_widgets.dart';
import '../../../../shared/widgets/media/user_avatar.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class HouseholdSettingsPage extends ConsumerStatefulWidget {
  const HouseholdSettingsPage({super.key});

  @override
  ConsumerState<HouseholdSettingsPage> createState() => _HouseholdSettingsPageState();
}

class _HouseholdSettingsPageState extends ConsumerState<HouseholdSettingsPage> {
  final _inviteController = TextEditingController();
  bool _isInviting = false;

  @override
  void dispose() {
    _inviteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(authStateProvider).value;
    final t = AppLocalizations.of(context)!;
    
    if (user == null || user.currentHouseholdId == null) {
       return const AppScaffold(body: Center(child: AppleLoadingIndicator()));
    }

    return AppScaffold(
      appBar: AdaptiveAppBar(
        title: 'Household Settings',
      ),
      body: StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance.collection('households').doc(user.currentHouseholdId).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: AppleLoadingIndicator());
          
          final data = snapshot.data!.data() ?? {};
          final memberIds = List<String>.from(data['memberIds'] ?? []);
          final name = data['name']?.toString() ?? 'My Kitchen';
          
          return ListView(
            padding: const EdgeInsets.all(AppSpacing.md),
            children: [
              Text('Household Name', style: AppTypography.headline),
              const SizedBox(height: AppSpacing.xs),
              Text(name, style: AppTypography.body),
              const Divider(height: AppSpacing.xl),
              
              Text('Members', style: AppTypography.headline),
              const SizedBox(height: AppSpacing.sm),
              for (final memberId in memberIds)
                _MemberTile(memberId: memberId, isOwner: memberId == data['ownerId']),
                
              const Divider(height: AppSpacing.xl),
              
              Text('Invite Member', style: AppTypography.headline),
              const SizedBox(height: AppSpacing.sm),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _inviteController,
                      decoration: const InputDecoration(
                        hintText: 'Enter user ID or email',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ElevatedButton(
                    onPressed: _isInviting ? null : () => _inviteMember(user.currentHouseholdId!),
                    child: _isInviting ? const AppleLoadingIndicator(size: 16) : const Text('Invite'),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _inviteMember(String householdId) async {
    final input = _inviteController.text.trim();
    if (input.isEmpty) return;

    setState(() => _isInviting = true);
    try {
      // Simplification: directly adding member for now. 
      // In a real app, this should be an invitation flow with confirmation.
      final userQuery = await FirebaseFirestore.instance.collection('users_public')
        .where('username', isEqualTo: input.toLowerCase())
        .limit(1).get();
        
      if (userQuery.docs.isEmpty) {
         if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('User not found')));
         return;
      }
      
      final invitedUserId = userQuery.docs.first.id;
      
      await FirebaseFirestore.instance.collection('households').doc(householdId).update({
        'memberIds': FieldValue.arrayUnion([invitedUserId]),
      });
      
      await FirebaseFirestore.instance.collection('users').doc(invitedUserId).update({
        'currentHouseholdId': householdId,
      });
      
      _inviteController.clear();
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Member added!')));
    } finally {
      if (mounted) setState(() => _isInviting = false);
    }
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({required this.memberId, required this.isOwner});
  final String memberId;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      future: FirebaseFirestore.instance.collection('users_public').doc(memberId).get(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox.shrink();
        final data = snapshot.data!.data() ?? {};
        final displayName = data['displayName']?.toString() ?? data['username']?.toString() ?? 'Unknown';
        
        return ListTile(
          contentPadding: EdgeInsets.zero,
          leading: UserAvatar(url: data['avatarUrl']?.toString(), radius: 20),
          title: Text(displayName, style: AppTypography.labelMedium),
          subtitle: isOwner ? const Text('Owner', style: TextStyle(fontSize: 12)) : null,
          trailing: isOwner ? null : IconButton(
            icon: const Icon(CupertinoIcons.person_remove, size: 18),
            onPressed: () {
               // Logic to remove member
            },
          ),
        );
      },
    );
  }
}
