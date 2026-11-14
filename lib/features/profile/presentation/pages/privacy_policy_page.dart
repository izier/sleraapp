import 'package:material_ui/material_ui.dart';

import '../../../../app/theme/app_theme_extension.dart';
import '../../../../app/theme/tokens/app_spacing.dart';
import '../../../../app/theme/tokens/app_typography.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import 'settings_detail_pages.dart';

class PrivacyPolicyPage extends StatelessWidget {
  const PrivacyPolicyPage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final ext = AppThemeExtension.of(context);

    return SettingsDetailScaffold(
      title: t.privacyPolicy,
      children: [
        SleraCard.elevated(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(t.privacyPolicyTitle, style: AppTypography.headline),
              const SizedBox(height: AppSpacing.xs),
              Text(
                t.effectiveDatePrefix('May 19, 2026'),
                style: AppTypography.caption1.copyWith(
                  color: ext.textSecondary,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Divider(height: 1, color: ext.dividerColor),
              const SizedBox(height: AppSpacing.md),
              _buildParagraph(
                'Slera is a recipe, cooking, and kitchen management application. This Privacy Policy explains how Slera collects, uses, stores, shares, and protects user information when users access or use the Slera mobile application and related services.',
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildHeader('1. Information We Collect'),
              _buildParagraph(
                'Slera may collect the following types of information depending on the features you use.',
              ),
              _buildSubHeader('1.1 Account Information'),
              _buildParagraph(
                'When you create an account or sign in to Slera, we may collect your Name, Email address, Profile photo, User ID, and authentication provider information (such as Google Sign-In).',
              ),
              _buildSubHeader('1.2 Recipe and Cooking Data'),
              _buildParagraph(
                'This includes recipe titles, ingredients, cooking steps, preparation and cooking times, serving sizes, custom notes, saved recipes, and recipe source links you import.',
              ),
              _buildSubHeader('1.3 Kitchen, Pantry, and Shopping Data'),
              _buildParagraph(
                'To coordinate kitchen management, we collect items in your pantry and shopping lists, including item names, quantities, units, and expiration dates.',
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildHeader('2. How We Use Your Information'),
              _buildParagraph(
                'We use your data to provide, maintain, and improve the app. This includes managing authentication, syncing data across your household kitchen, computing personalized restock recommendations, running local hands-free voice commands, and computing regional recipe cost estimates.',
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildHeader('3. Sharing and Collaboration'),
              _buildParagraph(
                'Household members linked to your Kitchen share common access to pantry logs and shopping sheets. Public profiles, recipes, and comments you explicitly share are visible to other Slera users. We do not sell user data to third parties.',
              ),
              const SizedBox(height: AppSpacing.lg),
              _buildHeader('4. Data Safety & Control'),
              _buildParagraph(
                'You can review and edit your data within the app. You may request account and data deletion at any time through the Account Settings pane, which clears all personal and private Firestore entries.',
              ),
              const SizedBox(height: AppSpacing.xl),
              Center(
                child: Text(
                  t.privacyPolicyContact('support@slera.app'),
                  style: AppTypography.caption1.copyWith(
                    color: ext.textSecondary,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildHeader(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs, top: AppSpacing.sm),
      child: Text(
        text,
        style: AppTypography.headline.copyWith(fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildSubHeader(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs, top: AppSpacing.sm),
      child: Text(text, style: AppTypography.bodyEmphasized),
    );
  }

  Widget _buildParagraph(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Text(text, style: AppTypography.body.copyWith(height: 1.4)),
    );
  }
}
