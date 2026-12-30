import 'package:equatable/equatable.dart';
import 'package:zad_almumin/config/local/l10n.dart';

enum MutashabihCategory {
  exact,
  opening,
  ending,
  similar;

  static MutashabihCategory fromDb(String? raw) {
    switch (raw) {
      case 'exact':
        return MutashabihCategory.exact;
      case 'opening':
        return MutashabihCategory.opening;
      case 'ending':
        return MutashabihCategory.ending;
      default:
        return MutashabihCategory.similar;
    }
  }

  String localizedLabel(AppStrings s) {
    switch (this) {
      case MutashabihCategory.exact:
        return s.mutashabihatCatExact;
      case MutashabihCategory.opening:
        return s.mutashabihatCatOpening;
      case MutashabihCategory.ending:
        return s.mutashabihatCatEnding;
      case MutashabihCategory.similar:
        return s.mutashabihatCatSimilar;
    }
  }
}

class MutashabihEntry extends Equatable {
  final int id;
  final int surahA;
  final int ayahA;
  final int pageA;
  final String surahANameAr;
  final int surahB;
  final int ayahB;
  final int pageB;
  final String surahBNameAr;
  final double similarity;
  final MutashabihCategory category;
  final String sharedPhrase;
  final String ayahAText;
  final String ayahBText;

  const MutashabihEntry({
    required this.id,
    required this.surahA,
    required this.ayahA,
    required this.pageA,
    required this.surahANameAr,
    required this.surahB,
    required this.ayahB,
    required this.pageB,
    required this.surahBNameAr,
    required this.similarity,
    required this.category,
    required this.sharedPhrase,
    required this.ayahAText,
    required this.ayahBText,
  });

  factory MutashabihEntry.fromMap(Map<String, dynamic> map) {
    return MutashabihEntry(
      id: (map['id'] as num?)?.toInt() ?? 0,
      surahA: (map['surah_a'] as num).toInt(),
      ayahA: (map['ayah_a'] as num).toInt(),
      pageA: (map['page_a'] as num).toInt(),
      surahANameAr: (map['surah_a_name'] as String?) ?? '',
      surahB: (map['surah_b'] as num).toInt(),
      ayahB: (map['ayah_b'] as num).toInt(),
      pageB: (map['page_b'] as num).toInt(),
      surahBNameAr: (map['surah_b_name'] as String?) ?? '',
      similarity: (map['similarity'] as num?)?.toDouble() ?? 0.0,
      category: MutashabihCategory.fromDb(map['category'] as String?),
      sharedPhrase: (map['shared_phrase'] as String?) ?? '',
      ayahAText: (map['ayah_a_text'] as String?) ?? '',
      ayahBText: (map['ayah_b_text'] as String?) ?? '',
    );
  }

  @override
  List<Object?> get props => [
        id,
        surahA,
        ayahA,
        surahB,
        ayahB,
        similarity,
        category,
      ];
}
