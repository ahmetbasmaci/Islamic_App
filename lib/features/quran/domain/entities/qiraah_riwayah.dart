import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:zad_almumin/config/local/l10n.dart';

/// Major Qari / Imam family owning two canonical Rawi transmissions.
enum QiraahImam {
  asim,
  nafi,
}

/// Supported Quran narrations (Riwayat).
/// Any two Riwayat can be read & compared side-by-side in real time.
enum QiraahRiwayah {
  hafsAsim,
  shubahAsim,
  warshNafi,
  qalunNafi,
}

/// Mushaf paper color themes selectable directly inside the Quran reader.
enum MushafPaperTheme {
  parchment,
  pureWhite,
  softSage,
  amoledNight;

  static MushafPaperTheme fromStorageKey(String? key) {
    for (final t in MushafPaperTheme.values) {
      if (t.name == key) return t;
    }
    return MushafPaperTheme.parchment;
  }

  Color backgroundColor({required bool isDark}) {
    if (isDark) {
      switch (this) {
        case MushafPaperTheme.amoledNight:
          return const Color(0xFF000000);
        case MushafPaperTheme.softSage:
          return const Color(0xFF0F1915);
        case MushafPaperTheme.pureWhite:
          return const Color(0xFF15171A);
        case MushafPaperTheme.parchment:
          return const Color(0xFF111513);
      }
    }
    switch (this) {
      case MushafPaperTheme.parchment:
        return const Color(0xFFFAF6EE);
      case MushafPaperTheme.pureWhite:
        return const Color(0xFFFFFFFF);
      case MushafPaperTheme.softSage:
        return const Color(0xFFEEF4EE);
      case MushafPaperTheme.amoledNight:
        return const Color(0xFF000000);
    }
  }

  bool effectiveIsDark({required bool systemIsDark}) {
    return this == MushafPaperTheme.amoledNight || systemIsDark;
  }

  Color inkColor({required bool isDark}) {
    final dark = effectiveIsDark(systemIsDark: isDark);
    return dark ? const Color(0xFFF4F0E4) : const Color(0xFF080808);
  }

  Color mutedTextColor({required bool isDark}) {
    final dark = effectiveIsDark(systemIsDark: isDark);
    return dark ? const Color(0xFFB8B2A3) : const Color(0xFF5D5340);
  }

  Color borderGoldColor({required bool isDark}) {
    final dark = effectiveIsDark(systemIsDark: isDark);
    return dark ? const Color(0xFF2C3530) : const Color(0xFFD8C7A0);
  }

  Color swatchPreviewColor() {
    switch (this) {
      case MushafPaperTheme.parchment:
        return const Color(0xFFFAF6EE);
      case MushafPaperTheme.pureWhite:
        return const Color(0xFFFFFFFF);
      case MushafPaperTheme.softSage:
        return const Color(0xFFDCEADF);
      case MushafPaperTheme.amoledNight:
        return const Color(0xFF0B0E0D);
    }
  }

  String localizedLabel(AppStrings s) {
    switch (this) {
      case MushafPaperTheme.parchment:
        return s.paperThemeParchment;
      case MushafPaperTheme.pureWhite:
        return s.paperThemeWhite;
      case MushafPaperTheme.softSage:
        return s.paperThemeSage;
      case MushafPaperTheme.amoledNight:
        return s.paperThemeAmoled;
    }
  }
}

class RiwayahProfile extends Equatable {
  final QiraahRiwayah riwayah;
  final QiraahImam imam;
  final String storageKey;
  final String nameAr;
  final String shortNameAr;
  final String imamNameAr;
  final String fontFamily;
  final int totalPages;
  final bool isKufiCounting;
  final String countingSystemAr;
  final QiraahRiwayah counterpart;

  const RiwayahProfile({
    required this.riwayah,
    required this.imam,
    required this.storageKey,
    required this.nameAr,
    required this.shortNameAr,
    required this.imamNameAr,
    required this.fontFamily,
    required this.totalPages,
    required this.isKufiCounting,
    required this.countingSystemAr,
    required this.counterpart,
  });

  String localizedName(AppStrings s) {
    switch (riwayah) {
      case QiraahRiwayah.hafsAsim:
        return s.quranRiwayahHafs;
      case QiraahRiwayah.shubahAsim:
        return s.quranRiwayahShubah;
      case QiraahRiwayah.warshNafi:
        return s.quranRiwayahWarsh;
      case QiraahRiwayah.qalunNafi:
        return s.quranRiwayahQalun;
    }
  }

  String localizedShortLabel(AppStrings s) {
    switch (riwayah) {
      case QiraahRiwayah.hafsAsim:
        return s.quranRiwayahHafsShort;
      case QiraahRiwayah.shubahAsim:
        return s.quranRiwayahShubahShort;
      case QiraahRiwayah.warshNafi:
        return s.quranRiwayahWarshShort;
      case QiraahRiwayah.qalunNafi:
        return s.quranRiwayahQalunShort;
    }
  }

  String localizedImam(AppStrings s) {
    switch (imam) {
      case QiraahImam.asim:
        return s.quranImamAsim;
      case QiraahImam.nafi:
        return s.qiraatImamNafi;
    }
  }

  String localizedCountingSystem(AppStrings s) {
    return isKufiCounting ? s.quranKufiCounting : s.quranMadaniCounting;
  }

  @override
  List<Object?> get props => [riwayah, imam, storageKey, fontFamily, totalPages];
}

abstract class RiwayahCatalog {
  static const String hafsFontFamily = 'kfgqpcHafs';
  static const String shubahFontFamily = 'kfgqpcShubah';
  static const String warshFontFamily = 'kfgqpcWarsh';
  static const String qalunFontFamily = 'kfgqpcQalun';

  static const int diffBitHafsShubah = 1;
  static const int diffBitWarshQalun = 2;
  static const int diffBitHafsWarsh = 4;
  static const int diffBitHafsQalun = 8;
  static const int diffBitShubahWarsh = 16;
  static const int diffBitShubahQalun = 32;

  static const RiwayahProfile hafs = RiwayahProfile(
    riwayah: QiraahRiwayah.hafsAsim,
    imam: QiraahImam.asim,
    storageKey: 'hafs_asim',
    nameAr: 'حفص عن عاصم',
    shortNameAr: 'حفص',
    imamNameAr: 'عاصم الكوفي',
    fontFamily: hafsFontFamily,
    totalPages: 604,
    isKufiCounting: true,
    countingSystemAr: 'العدّ الكوفي (٦٢٣٦ آية)',
    counterpart: QiraahRiwayah.shubahAsim,
  );

  static const RiwayahProfile shubah = RiwayahProfile(
    riwayah: QiraahRiwayah.shubahAsim,
    imam: QiraahImam.asim,
    storageKey: 'shubah_asim',
    nameAr: 'شعبة عن عاصم',
    shortNameAr: 'شعبة',
    imamNameAr: 'عاصم الكوفي',
    fontFamily: shubahFontFamily,
    totalPages: 604,
    isKufiCounting: true,
    countingSystemAr: 'العدّ الكوفي (٦٢٣٦ آية)',
    counterpart: QiraahRiwayah.hafsAsim,
  );

  static const RiwayahProfile warsh = RiwayahProfile(
    riwayah: QiraahRiwayah.warshNafi,
    imam: QiraahImam.nafi,
    storageKey: 'warsh_nafi',
    nameAr: 'ورش عن نافع',
    shortNameAr: 'ورش',
    imamNameAr: 'نافع المدني',
    fontFamily: warshFontFamily,
    totalPages: 604,
    isKufiCounting: false,
    countingSystemAr: 'العدّ المدني الأخير (٦٢١٤ آية)',
    counterpart: QiraahRiwayah.qalunNafi,
  );

  static const RiwayahProfile qalun = RiwayahProfile(
    riwayah: QiraahRiwayah.qalunNafi,
    imam: QiraahImam.nafi,
    storageKey: 'qalun_nafi',
    nameAr: 'قالون عن نافع',
    shortNameAr: 'قالون',
    imamNameAr: 'نافع المدني',
    fontFamily: qalunFontFamily,
    totalPages: 604,
    isKufiCounting: false,
    countingSystemAr: 'العدّ المدني الأخير (٦٢١٤ آية)',
    counterpart: QiraahRiwayah.warshNafi,
  );

  static const List<RiwayahProfile> all = [hafs, shubah, warsh, qalun];

  static RiwayahProfile byType(QiraahRiwayah riwayah) {
    return all.firstWhere(
      (profile) => profile.riwayah == riwayah,
      orElse: () => hafs,
    );
  }

  static List<RiwayahProfile> forImam(QiraahImam imam) {
    return all.where((p) => p.imam == imam).toList();
  }

  static QiraahRiwayah fromStorageKey(String? key) {
    return all
        .firstWhere(
          (profile) => profile.storageKey == key,
          orElse: () => hafs,
        )
        .riwayah;
  }

  /// SQLite column holding the raw text of [riwayah] in `mushaf_words`.
  static String dbColumnFor(QiraahRiwayah riwayah) {
    switch (riwayah) {
      case QiraahRiwayah.hafsAsim:
        return 'hafs_text';
      case QiraahRiwayah.shubahAsim:
        return 'COALESCE(shubah_text, hafs_text)';
      case QiraahRiwayah.warshNafi:
        return 'COALESCE(warsh_text, hafs_text)';
      case QiraahRiwayah.qalunNafi:
        return 'COALESCE(qalun_text, warsh_text, hafs_text)';
    }
  }

  /// Returns true when both Riwayat transmit from the same Imam (e.g. Hafs↔Shu'bah or Warsh↔Qalun).
  static bool isSameImamPair(QiraahRiwayah a, QiraahRiwayah b) {
    return byType(a).imam == byType(b).imam;
  }

  /// 6-bit semantic diff bitmask flag matching `scripts/build_mushaf_qiraat_db.py`.
  static int diffBitFor(QiraahRiwayah a, QiraahRiwayah b) {
    if (a == b) return 0;
    final pair = {a, b};
    if (pair.contains(QiraahRiwayah.hafsAsim) && pair.contains(QiraahRiwayah.shubahAsim)) {
      return diffBitHafsShubah;
    }
    if (pair.contains(QiraahRiwayah.warshNafi) && pair.contains(QiraahRiwayah.qalunNafi)) {
      return diffBitWarshQalun;
    }
    if (pair.contains(QiraahRiwayah.hafsAsim) && pair.contains(QiraahRiwayah.warshNafi)) {
      return diffBitHafsWarsh;
    }
    if (pair.contains(QiraahRiwayah.hafsAsim) && pair.contains(QiraahRiwayah.qalunNafi)) {
      return diffBitHafsQalun;
    }
    if (pair.contains(QiraahRiwayah.shubahAsim) && pair.contains(QiraahRiwayah.warshNafi)) {
      return diffBitShubahWarsh;
    }
    return diffBitShubahQalun;
  }
}
