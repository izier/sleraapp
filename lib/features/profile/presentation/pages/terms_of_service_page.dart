import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../app/router/route_names.dart';
import '../../../../core/legal/legal_documents.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../shared/widgets/layout/slera_card.dart';
import '../../../../shared/widgets/text/markdown_content_view.dart';
import 'settings_detail_pages.dart';

class TermsOfServicePage extends StatelessWidget {
  const TermsOfServicePage({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context)!;
    final locale = Localizations.localeOf(context);

    return SettingsDetailScaffold(
      title: t.termsOfService,
      onBackPressed: () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        } else {
          context.go(RouteNames.landing);
        }
      },
      children: [
        SleraCard.elevated(
          child: MarkdownContentView(
            data: LegalDocuments.getTermsOfService(locale),
          ),
        ),
      ],
    );
  }
}
