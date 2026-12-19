import 'package:flutter/material.dart';

import '../../config/theme/app_themes.dart';
import '../../config/theme/theme_colors.dart';
import '../../features/pray_times/pray_times.dart';

extension ContextExtentions on BuildContext {
  double get height => MediaQuery.of(this).size.height;
  double get width => MediaQuery.of(this).size.width;
  ThemeData get theme => Theme.of(this);
  ThemeColors get themeColors => ThemeColors(
        brightness: Theme.of(this).brightness,
        background: Theme.of(this).colorScheme.surface,
        primary: Theme.of(this).colorScheme.primary,
        secondary: Theme.of(this).colorScheme.secondary,
        third: isDark ? AppThemes.darkColor.third : AppThemes.lightColor.third,
        success: isDark ? AppThemes.darkColor.success : AppThemes.lightColor.success,
        error: Theme.of(this).colorScheme.error,
        warning: isDark ? AppThemes.darkColor.warning : AppThemes.lightColor.warning,
        onBackground: Theme.of(this).colorScheme.onSurface,
        onError: Theme.of(this).colorScheme.onError,
        onSuccess: isDark ? AppThemes.darkColor.onSuccess : AppThemes.lightColor.onSuccess,
      );
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
  String? get currentRoute => ModalRoute.of(this)?.settings.name;
  String get localeCode => Localizations.localeOf(this).languageCode;
  bool get isArabicLang => localeCode == 'ar';

  double textScaler(double fontSize) => MediaQuery.of(this).textScaler.scale(fontSize);
}

extension IntExtentions on int {
  String get formated3 => toString().padLeft(3, '0');
  String get formated2 => toString().padLeft(2, '0');
  String get arabicNumber => toString()
      .replaceAll('0', '٠')
      .replaceAll('1', '١')
      .replaceAll('2', '٢')
      .replaceAll('3', '٣')
      .replaceAll('4', '٤')
      .replaceAll('5', '٥')
      .replaceAll('6', '٦')
      .replaceAll('7', '٧')
      .replaceAll('8', '٨')
      .replaceAll('9', '٩');

  /// Formats digits as Eastern Arabic numerals when [localeCode] is `'ar'`,
  /// and standard Western digits for other locales (e.g. `'en'`, `'tr'`).
  String localizedNumber(String localeCode) =>
      localeCode == 'ar' ? arabicNumber : toString();
}

extension StringExtentions on String {
  bool get isBasmalah {
    final normalized = trim().removeTashkilAndSpace;
    return normalized == 'بسماللهالرحمنالرحيم';
  }
  Time get apiTimeStringToTimeModel {
    try {
      final time = split(':');
      return Time(hour: int.parse(time[0]), minute: int.parse(time[1]));
    } catch (e) {
      return Time(hour: 0, minute: 0);
    }
  }

  String get removeTashkil {
    String newValue = replaceAll('ٱ', 'ا') //change alef
        .replaceAll('\u0610', '') //ARABIC SIGN SALLALLAHOU ALAYHE WA SALLAM
        .replaceAll('\u0611', '') //ARABIC SIGN ALAYHE ASSALLAM
        .replaceAll('\u0612', '') //ARABIC SIGN RAHMATULLAH ALAYHE
        .replaceAll('\u0613', '') //ARABIC SIGN RADI ALLAHOU ANHU
        .replaceAll('\u0614', '') //ARABIC SIGN TAKHALLUS

        //Remove koranic anotation
        .replaceAll('\u0615', '') //ARABIC SMALL HIGH TAH
        .replaceAll('\u0616', '') //ARABIC SMALL HIGH LIGATURE ALEF WITH LAM WITH YEH
        .replaceAll('\u0617', '') //ARABIC SMALL HIGH ZAIN
        .replaceAll('\u0618', '') //ARABIC SMALL FATHA
        .replaceAll('\u0619', '') //ARABIC SMALL DAMMA
        .replaceAll('\u061A', '') //ARABIC SMALL KASRA
        .replaceAll('\u06D6', '') //ARABIC SMALL HIGH LIGATURE SAD WITH LAM WITH ALEF MAKSURA
        .replaceAll('\u06D7', '') //ARABIC SMALL HIGH LIGATURE QAF WITH LAM WITH ALEF MAKSURA
        .replaceAll('\u06D8', '') //ARABIC SMALL HIGH MEEM INITIAL FORM
        .replaceAll('\u06D9', '') //ARABIC SMALL HIGH LAM ALEF
        .replaceAll('\u06DA', '') //ARABIC SMALL HIGH JEEM
        .replaceAll('\u06DB', '') //ARABIC SMALL HIGH THREE DOTS
        .replaceAll('\u06DC', '') //ARABIC SMALL HIGH SEEN
        .replaceAll('\u06DD', '') //ARABIC END OF AYAH
        .replaceAll('\u06DE', '') //ARABIC START OF RUB EL HIZB
        .replaceAll('\u06DF', '') //ARABIC SMALL HIGH ROUNDED ZERO
        .replaceAll('\u06E0', '') //ARABIC SMALL HIGH UPRIGHT RECTANGULAR ZERO
        .replaceAll('\u06E1', '') //ARABIC SMALL HIGH DOTLESS HEAD OF KHAH
        .replaceAll('\u06E2', '') //ARABIC SMALL HIGH MEEM ISOLATED FORM
        .replaceAll('\u06E3', '') //ARABIC SMALL LOW SEEN
        .replaceAll('\u06E4', '') //ARABIC SMALL HIGH MADDA
        .replaceAll('\u06E5', '') //ARABIC SMALL WAW
        .replaceAll('\u06E6', '') //ARABIC SMALL YEH
        .replaceAll('\u06E7', '') //ARABIC SMALL HIGH YEH
        .replaceAll('\u06E8', '') //ARABIC SMALL HIGH NOON
        .replaceAll('\u06E9', '') //ARABIC PLACE OF SAJDAH
        .replaceAll('\u06EA', '') //ARABIC EMPTY CENTRE LOW STOP
        .replaceAll('\u06EB', '') //ARABIC EMPTY CENTRE HIGH STOP
        .replaceAll('\u06EC', '') //ARABIC ROUNDED HIGH STOP WITH FILLED CENTRE
        .replaceAll('\u06ED', '') //ARABIC SMALL LOW MEEM

        //Remove tatweel
        .replaceAll('\u0640', '')

        //Remove tashkeel
        .replaceAll('\u064B', '') //ARABIC FATHATAN
        .replaceAll('\u064C', '') //ARABIC DAMMATAN
        .replaceAll('\u064D', '') //ARABIC KASRATAN
        .replaceAll('\u064E', '') //ARABIC FATHA
        .replaceAll('\u064F', '') //ARABIC DAMMA
        .replaceAll('\u0650', '') //ARABIC KASRA
        .replaceAll('\u0651', '') //ARABIC SHADDA
        .replaceAll('\u0652', '') //ARABIC SUKUN

        .replaceAll('\u0654', '') //ARABIC HAMZA ABOVE
        .replaceAll('\u0655', '') //ARABIC HAMZA BELOW

        .replaceAll('\u0656', '') //ARABIC SUBSCRIPT ALEF
        .replaceAll('\u0657', '') //ARABIC INVERTED DAMMA
        .replaceAll('\u0658', '') //ARABIC MARK NOON GHUNNA
        .replaceAll('\u0659', '') //ARABIC ZWARAKAY
        .replaceAll('\u065A', '') //ARABIC VOWEL SIGN SMALL V ABOVE
        .replaceAll('\u065B', '') //ARABIC VOWEL SIGN INVERTED SMALL V ABOVE
        .replaceAll('\u065C', '') //ARABIC VOWEL SIGN DOT BELOW
        .replaceAll('\u065D', '') //ARABIC REVERSED DAMMA

        .replaceAll('\u065E', '') //ARABIC FATHA WITH TWO DOTS
        .replaceAll('\u065F', '') //ARABIC WAVY HAMZA BELOW
        .replaceAll('\u0670', '') //ARABIC LETTER SUPERSCRIPT ALEF
        .replaceAll('\u08F0', '') //ARABIC OPEN FATHATAN (KFGQPC v18)
        .replaceAll('\u08F1', '') //ARABIC OPEN DAMMATAN (KFGQPC v18)
        .replaceAll('\u08F2', '') //ARABIC OPEN KASRATAN (KFGQPC v18)

        .replaceAll('\u064A\u0653', 'يا') //ARABIC MADDAH ABOVE
        .replaceAll('\u0653', '') //ARABIC MADDAH ABOVE

        //Replace Waw Hamza Above by Waw
        .replaceAll('\u0624', '\u0648')

        //Replace Ta Marbuta by Ha
        // .replaceAll('\u0629', '\u0647')

        //Replace Ya
        // and Ya Hamza Above by Alif Maksura
        // .replaceAll('\u064A', '\u0649')
        // .replaceAll('\u0626', '\u0649')
        .replaceAll('\u0626', '\u064A')

        // Replace Alifs with Hamza Above/Below
        // and with Madda Above by Alif
        .replaceAll('\u0622', '\u0627')
        .replaceAll('\u0623', '\u0627')
        .replaceAll('\u0625', '\u0627');

    return newValue;
  }

  String get removeTashkilAndSpace {
    return removeTashkil.replaceAll(' ', '');
  }

  String get removeSurahString {
    return replaceAll('سُورَةُ', '');
  }
}

extension DateTimeExtention on DateTime {
  String get formattedDate => '$year/${month.formated2}/${day.formated2}/${hour.formated2}:${minute.formated2}';
}
