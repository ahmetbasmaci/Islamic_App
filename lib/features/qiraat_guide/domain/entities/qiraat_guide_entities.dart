import 'package:equatable/equatable.dart';
import '../../../quran/domain/entities/qiraah_riwayah.dart';

/// Represents a canonical Qari (Imam of Qira'at) paired with their two Rawis.
/// Extensible for all Ten Qira'at (Nafi', Ibn Kathir, Abu Amr, etc.).
class QariPair extends Equatable {
  final String id;
  final String imamNameAr;
  final String cityAr;
  final String firstRawiAr;
  final String secondRawiAr;
  final QiraahRiwayah? primaryRiwayah;
  final QiraahRiwayah? secondaryRiwayah;
  final bool isAvailable;

  const QariPair({
    required this.id,
    required this.imamNameAr,
    required this.cityAr,
    required this.firstRawiAr,
    required this.secondRawiAr,
    this.primaryRiwayah,
    this.secondaryRiwayah,
    required this.isAvailable,
  });

  @override
  List<Object?> get props => [id, imamNameAr, isAvailable];
}

class QiraatRuleExample extends Equatable {
  final String hafsWord;
  final String shubahWord;
  final String surahRefAr;
  final int pageNumber;

  const QiraatRuleExample({
    required this.hafsWord,
    required this.shubahWord,
    required this.surahRefAr,
    required this.pageNumber,
  });

  @override
  List<Object?> get props => [hafsWord, shubahWord, pageNumber];
}

class QiraatPrincipleRule extends Equatable {
  final String id;
  final String titleAr;
  final String categoryAr;
  final String explanationAr;
  final List<QiraatRuleExample> examples;

  const QiraatPrincipleRule({
    required this.id,
    required this.titleAr,
    required this.categoryAr,
    required this.explanationAr,
    required this.examples,
  });

  @override
  List<Object?> get props => [id, titleAr];
}
