import '../../../../../l10n/app_localizations.dart';

String unitLabel(AppLocalizations t, String unit) {
  final u = unit.toLowerCase().trim();
  switch (u) {
    case 'g':
      return t.unitGram;
    case 'kg':
      return t.unitKilogram;
    case 'ml':
      return t.unitMilliliter;
    case 'l':
    case 'liter':
      return t.unitLiter;
    case 'pcs':
      return t.unitPiece;
    case 'tbsp':
    case 'sdm':
      return t.unitTablespoon;
    case 'tsp':
    case 'sdt':
      return t.unitTeaspoon;
    case 'cup':
    case 'gelas':
      return t.unitCup;
    case 'lb':
      return t.unitPound;
    case 'oz':
      return t.unitOunce;
    case 'ons':
      return t
          .unitOunce; // Map both to the same localized key if appropriate, or add unitOns
    case 'pt':
      return t.unitPint;
    case 'qt':
      return t.unitQuart;
    case 'gal':
      return t.unitGallon;
    case 'pinch':
      return t.unitPinch;
    case 'dash':
      return t.unitDash;
    case 'handful':
      return t.unitHandful;
    case 'clove':
      return t.unitClove;
    case 'bunch':
      return t.unitBunch;
    case 'pack':
      return t.unitPack;
    case 'can':
      return t.unitCan;
    case 'jar':
      return t.unitJar;
    case 'bottle':
      return t.unitBottle;
    case 'slice':
      return t.unitSlice;
    case 'butir':
      return t.unitButir;
    case 'siung':
      return t.unitSiung;
    case 'ikat':
      return t.unitIkat;
    case 'bungkus':
      return t.unitBungkus;
    case 'potong':
      return t.unitPotong;
    case 'kaleng':
      return t.unitKaleng;
    case 'botol':
      return t.unitBotol;
    case 'cubit':
      return t.unitCubit;
    case 'genggam':
      return t.unitGenggam;
    default:
      return unit;
  }
}
