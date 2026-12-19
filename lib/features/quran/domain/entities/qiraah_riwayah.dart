import 'package:equatable/equatable.dart';
import 'package:zad_almumin/config/local/l10n.dart';

/// Supported Quran narrations (Riwayat).
/// Designed under Open/Closed principle so adding Warsh, Qalun, Duri, etc.
/// only requires registering a new RiwayahProfile in [RiwayahCatalog].
enum QiraahRiwayah {
  hafsAsim,
  shubahAsim,
}

class RiwayahProfile extends Equatable {
  final QiraahRiwayah riwayah;
  final String storageKey;
  final String nameAr;
  final String shortNameAr;
  final String imamNameAr;
  final String fontFamily;
  final int totalPages;
  final String countingSystemAr;
  final QiraahRiwayah counterpart;

  const RiwayahProfile({
    required this.riwayah,
    required this.storageKey,
    required this.nameAr,
    required this.shortNameAr,
    required this.imamNameAr,
    required this.fontFamily,
    required this.totalPages,
    required this.countingSystemAr,
    required this.counterpart,
  });

  String localizedName(AppStrings s) {
    switch (riwayah) {
      case QiraahRiwayah.hafsAsim:
        return s.quranRiwayahHafs;
      case QiraahRiwayah.shubahAsim:
        return s.quranRiwayahShubah;
    }
  }

  String localizedShortLabel(AppStrings s) {
    switch (riwayah) {
      case QiraahRiwayah.hafsAsim:
        return s.quranRiwayahHafsShort;
      case QiraahRiwayah.shubahAsim:
        return s.quranRiwayahShubahShort;
    }
  }

  String localizedImam(AppStrings s) {
    switch (riwayah) {
      case QiraahRiwayah.hafsAsim:
      case QiraahRiwayah.shubahAsim:
        return s.quranImamAsim;
    }
  }

  String localizedCountingSystem(AppStrings s) {
    switch (riwayah) {
      case QiraahRiwayah.hafsAsim:
      case QiraahRiwayah.shubahAsim:
        return s.quranKufiCounting;
    }
  }

  @override
  List<Object?> get props => [riwayah, storageKey, fontFamily, totalPages];
}

abstract class RiwayahCatalog {
  static const String hafsFontFamily = 'kfgqpcHafs';
  static const String shubahFontFamily = 'kfgqpcShubah';

  static const RiwayahProfile hafs = RiwayahProfile(
    riwayah: QiraahRiwayah.hafsAsim,
    storageKey: 'hafs_asim',
    nameAr: 'حفص عن عاصم',
    shortNameAr: 'حفص',
    imamNameAr: 'عاصم الكوفي',
    fontFamily: hafsFontFamily,
    totalPages: 604,
    countingSystemAr: 'العدّ الكوفي (٦٢٣٦ آية)',
    counterpart: QiraahRiwayah.shubahAsim,
  );

  static const RiwayahProfile shubah = RiwayahProfile(
    riwayah: QiraahRiwayah.shubahAsim,
    storageKey: 'shubah_asim',
    nameAr: 'شعبة عن عاصم',
    shortNameAr: 'شعبة',
    imamNameAr: 'عاصم الكوفي',
    fontFamily: shubahFontFamily,
    totalPages: 604,
    countingSystemAr: 'العدّ الكوفي (٦٢٣٦ آية)',
    counterpart: QiraahRiwayah.hafsAsim,
  );

  static const List<RiwayahProfile> all = [hafs, shubah];

  static RiwayahProfile byType(QiraahRiwayah riwayah) {
    return all.firstWhere(
      (profile) => profile.riwayah == riwayah,
      orElse: () => hafs,
    );
  }

  static QiraahRiwayah fromStorageKey(String? key) {
    return all
        .firstWhere(
          (profile) => profile.storageKey == key,
          orElse: () => hafs,
        )
        .riwayah;
  }
}
