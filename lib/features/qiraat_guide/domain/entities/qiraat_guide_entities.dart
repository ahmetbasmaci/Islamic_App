import 'package:equatable/equatable.dart';
import '../../../../config/local/l10n.dart';
import '../../../../core/extentions/dart_extention.dart';
import '../../../quran/domain/entities/qiraah_riwayah.dart';

typedef QiraatStringResolver = String Function(AppStrings strings);

/// Represents a canonical Qari (Imam of Qira'at) paired with their two Rawis.
/// Extensible for all Ten Qira'at (Nafi', Ibn Kathir, Abu Amr, etc.).
class QariPair extends Equatable {
  final String id;
  final QiraatStringResolver resolveImamName;
  final QiraatStringResolver resolveCity;
  final QiraatStringResolver resolveFirstRawi;
  final QiraatStringResolver resolveSecondRawi;
  final QiraahRiwayah? primaryRiwayah;
  final QiraahRiwayah? secondaryRiwayah;
  final bool isAvailable;

  const QariPair({
    required this.id,
    required this.resolveImamName,
    required this.resolveCity,
    required this.resolveFirstRawi,
    required this.resolveSecondRawi,
    this.primaryRiwayah,
    this.secondaryRiwayah,
    required this.isAvailable,
  });

  String imamName(AppStrings s) => resolveImamName(s);
  String city(AppStrings s) => resolveCity(s);
  String firstRawi(AppStrings s) => resolveFirstRawi(s);
  String secondRawi(AppStrings s) => resolveSecondRawi(s);

  @override
  List<Object?> get props => [id, isAvailable];
}

class QiraatRuleExample extends Equatable {
  final String hafsWord;
  final String shubahWord;
  final QiraatStringResolver resolveSurahName;
  final int ayahNumber;
  final int pageNumber;

  const QiraatRuleExample({
    required this.hafsWord,
    required this.shubahWord,
    required this.resolveSurahName,
    required this.ayahNumber,
    required this.pageNumber,
  });

  String surahRef(AppStrings s, {required bool isArabic}) => s.qiraatExampleRef(
        resolveSurahName(s),
        isArabic ? ayahNumber.arabicNumber : ayahNumber.toString(),
      );

  @override
  List<Object?> get props => [hafsWord, shubahWord, ayahNumber, pageNumber];
}

class QiraatPrincipleRule extends Equatable {
  final String id;
  final QiraatStringResolver resolveTitle;
  final QiraatStringResolver resolveCategory;
  final QiraatStringResolver resolveExplanation;
  final List<QiraatRuleExample> examples;

  const QiraatPrincipleRule({
    required this.id,
    required this.resolveTitle,
    required this.resolveCategory,
    required this.resolveExplanation,
    required this.examples,
  });

  String title(AppStrings s) => resolveTitle(s);
  String category(AppStrings s) => resolveCategory(s);
  String explanation(AppStrings s) => resolveExplanation(s);

  @override
  List<Object?> get props => [id];
}
