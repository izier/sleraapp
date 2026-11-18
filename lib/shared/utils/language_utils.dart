import 'package:flag/flag.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme/tokens/app_colors.dart';
import '../../l10n/app_localizations.dart';

FlagsCode flagForLocale(Locale loc) {
  final lang = loc.languageCode.toLowerCase();
  final country = loc.countryCode?.toUpperCase();
  switch (lang) {
    case 'id':
      return FlagsCode.ID;
    case 'en':
      return country == 'GB' ? FlagsCode.GB : FlagsCode.US;
    case 'ja':
      return FlagsCode.JP;
    case 'de':
      return FlagsCode.DE;
    case 'fr':
      return FlagsCode.FR;
    case 'es':
      return FlagsCode.ES;
    case 'it':
      return FlagsCode.IT;
    case 'zh':
      return FlagsCode.CN;
    case 'ko':
      return FlagsCode.KR;
    case 'hi':
      return FlagsCode.IN;
    default:
      if (country != null && FlagsCode.values.any((e) => e.name == country)) {
        return FlagsCode.values.firstWhere((e) => e.name == country);
      }
      return FlagsCode.US;
  }
}

String nameForLocale(Locale loc, AppLocalizations t) {
  switch (loc.languageCode.toLowerCase()) {
    case 'id':
      return t.indonesian;
    case 'en':
    default:
      return t.english;
  }
}

/// Resolves the corresponding [FlagsCode] for an onboarding/personalization region.
/// Returns `null` for `'Other'` or unmapped international regions.
FlagsCode? flagForRegion(String region) {
  switch (region.trim().toLowerCase()) {
    case 'indonesia':
      return FlagsCode.ID;
    case 'usa':
    case 'united states':
    case 'us':
      return FlagsCode.US;
    case 'uk':
    case 'united kingdom':
    case 'gb':
      return FlagsCode.GB;
    case 'europe':
    case 'eu':
      return FlagsCode.EU;
    case 'australia':
    case 'au':
      return FlagsCode.AU;
    case 'japan':
    case 'jp':
      return FlagsCode.JP;
    case 'korea':
    case 'south korea':
    case 'kr':
      return FlagsCode.KR;
    case 'mexico':
    case 'mx':
      return FlagsCode.MX;
    case 'india':
    case 'in':
      return FlagsCode.IN;
    case 'other':
      return null;
    default:
      final upper = region.trim().toUpperCase();
      if (upper.length == 2 && FlagsCode.values.any((e) => e.name == upper)) {
        return FlagsCode.values.firstWhere((e) => e.name == upper);
      }
      return null;
  }
}

/// Resolves the corresponding [FlagsCode] for a culinary tradition / cuisine.
/// Returns `null` when a custom cuisine does not map to a known flag.
FlagsCode? flagForCuisine(String cuisine) {
  switch (cuisine.trim().toLowerCase()) {
    case 'indonesian':
    case 'indonesia':
    case 'nusantara':
      return FlagsCode.ID;
    case 'japanese':
    case 'japan':
      return FlagsCode.JP;
    case 'italian':
    case 'italy':
      return FlagsCode.IT;
    case 'mexican':
    case 'mexico':
      return FlagsCode.MX;
    case 'indian':
    case 'india':
      return FlagsCode.IN;
    case 'chinese':
    case 'china':
      return FlagsCode.CN;
    case 'french':
    case 'france':
      return FlagsCode.FR;
    case 'thai':
    case 'thailand':
      return FlagsCode.TH;
    case 'mediterranean':
      return FlagsCode.EU;
    case 'african':
    case 'south african':
      return FlagsCode.ZA;
    case 'vietnamese':
    case 'vietnam':
      return FlagsCode.VN;
    case 'middle eastern':
    case 'arabian':
      return FlagsCode.SA;
    case 'korean':
    case 'korea':
      return FlagsCode.KR;
    case 'spanish':
    case 'spain':
      return FlagsCode.ES;
    case 'greek':
    case 'greece':
      return FlagsCode.GR;
    case 'turkish':
    case 'turkey':
      return FlagsCode.TR;
    case 'brazilian':
    case 'brazil':
      return FlagsCode.BR;
    case 'american':
    case 'usa':
      return FlagsCode.US;
    case 'british':
    case 'english':
    case 'uk':
      return FlagsCode.GB;
    case 'german':
    case 'germany':
      return FlagsCode.DE;
    case 'filipino':
    case 'philippines':
      return FlagsCode.PH;
    case 'malaysian':
    case 'malaysia':
      return FlagsCode.MY;
    case 'singaporean':
    case 'singapore':
      return FlagsCode.SG;
    case 'taiwanese':
    case 'taiwan':
      return FlagsCode.TW;
    case 'lebanese':
    case 'lebanon':
      return FlagsCode.LB;
    case 'moroccan':
    case 'morocco':
      return FlagsCode.MA;
    case 'ethiopian':
    case 'ethiopia':
      return FlagsCode.ET;
    case 'nigerian':
    case 'nigeria':
      return FlagsCode.NG;
    case 'egyptian':
    case 'egypt':
      return FlagsCode.EG;
    case 'portuguese':
    case 'portugal':
      return FlagsCode.PT;
    case 'peruvian':
    case 'peru':
      return FlagsCode.PE;
    case 'argentinian':
    case 'argentine':
    case 'argentina':
      return FlagsCode.AR;
    case 'pakistani':
    case 'pakistan':
      return FlagsCode.PK;
    case 'dutch':
    case 'netherlands':
      return FlagsCode.NL;
    case 'swedish':
    case 'sweden':
      return FlagsCode.SE;
    case 'polish':
    case 'poland':
      return FlagsCode.PL;
    case 'russian':
    case 'russia':
      return FlagsCode.RU;
    case 'australian':
    case 'australia':
      return FlagsCode.AU;
    case 'canadian':
    case 'canada':
      return FlagsCode.CA;
    default:
      final upper = cuisine.trim().toUpperCase();
      if (upper.length == 2 && FlagsCode.values.any((e) => e.name == upper)) {
        return FlagsCode.values.firstWhere((e) => e.name == upper);
      }
      return null;
  }
}

/// Standardized flag badge widget aligned with the Slera language picker.
class SleraFlagIcon extends StatelessWidget {
  const SleraFlagIcon({
    super.key,
    required this.code,
    this.width = 20,
    this.height = 14,
    this.borderRadius = 2.5,
  });

  final FlagsCode code;
  final double width;
  final double height;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(
          color: isDark ? AppColors.borderDark : AppColors.borderLight,
          width: 0.5,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          (borderRadius - 0.5).clamp(0.0, borderRadius),
        ),
        child: Flag.fromCode(
          code,
          height: height,
          width: width,
          fit: BoxFit.cover,
        ),
      ),
    );
  }
}
