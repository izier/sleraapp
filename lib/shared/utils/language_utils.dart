import 'package:flag/flag.dart';
import 'package:flutter/widgets.dart';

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
