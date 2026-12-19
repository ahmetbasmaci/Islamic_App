import 'package:equatable/equatable.dart';
import 'qiraah_riwayah.dart';

enum MushafLineType {
  surahHeader,
  basmalah,
  ayah,
}

enum WordDiffCategory {
  letters,
  harakat,
  imalahMark;

  static WordDiffCategory? fromDb(String? value) {
    switch (value) {
      case 'letters':
        return WordDiffCategory.letters;
      case 'harakat':
        return WordDiffCategory.harakat;
      case 'imalah_mark':
        return WordDiffCategory.imalahMark;
      default:
        return null;
    }
  }

  String get arabicLabel {
    switch (this) {
      case WordDiffCategory.letters:
        return 'اختلاف حروف / فرش';
      case WordDiffCategory.harakat:
        return 'اختلاف حركة / إدغام';
      case WordDiffCategory.imalahMark:
        return 'إمالة / همز / علامة قراءة';
    }
  }
}

class MushafWord extends Equatable {
  final int id;
  final int page;
  final int lineNumber;
  final int positionInLine;
  final int surahNumber;
  final int ayahNumber;
  final int wordIndexInAyah;
  final bool isAyahEnd;
  final String hafsText;
  final String? shubahText;
  final WordDiffCategory? diffCategory;

  const MushafWord({
    required this.id,
    required this.page,
    required this.lineNumber,
    required this.positionInLine,
    required this.surahNumber,
    required this.ayahNumber,
    required this.wordIndexInAyah,
    required this.isAyahEnd,
    required this.hafsText,
    this.shubahText,
    this.diffCategory,
  });

  bool get hasDiffBetweenHafsAndShubah =>
      !isAyahEnd && shubahText != null && shubahText != hafsText;

  String textFor(QiraahRiwayah riwayah) {
    switch (riwayah) {
      case QiraahRiwayah.hafsAsim:
        return hafsText;
      case QiraahRiwayah.shubahAsim:
        return shubahText ?? hafsText;
    }
  }

  String counterpartTextFor(QiraahRiwayah activeRiwayah) {
    final counterpart = RiwayahCatalog.byType(activeRiwayah).counterpart;
    return textFor(counterpart);
  }

  factory MushafWord.fromMap(Map<String, dynamic> map) {
    return MushafWord(
      id: map['id'] as int,
      page: map['page'] as int,
      lineNumber: map['line_number'] as int,
      positionInLine: map['position_in_line'] as int,
      surahNumber: map['surah_number'] as int,
      ayahNumber: map['ayah_number'] as int,
      wordIndexInAyah: map['word_index_in_ayah'] as int,
      isAyahEnd: (map['is_ayah_end'] as int) == 1,
      hafsText: map['hafs_text'] as String,
      shubahText: map['shubah_text'] as String?,
      diffCategory: WordDiffCategory.fromDb(map['diff_category'] as String?),
    );
  }

  @override
  List<Object?> get props => [id, page, lineNumber, surahNumber, ayahNumber, wordIndexInAyah];
}

class MushafLine extends Equatable {
  final int page;
  final int lineNumber;
  final MushafLineType lineType;
  final int surahNumber;
  final String surahNameAr;
  final bool isCentered;
  final List<MushafWord> words;

  const MushafLine({
    required this.page,
    required this.lineNumber,
    required this.lineType,
    required this.surahNumber,
    required this.surahNameAr,
    required this.isCentered,
    required this.words,
  });

  @override
  List<Object?> get props => [page, lineNumber, lineType, surahNumber, isCentered, words];
}

class MushafPageLayout extends Equatable {
  final int pageNumber;
  final int juz;
  final int primarySurahNumber;
  final String primarySurahNameAr;
  final List<MushafLine> lines;
  final int diffWordsCount;

  const MushafPageLayout({
    required this.pageNumber,
    required this.juz,
    required this.primarySurahNumber,
    required this.primarySurahNameAr,
    required this.lines,
    required this.diffWordsCount,
  });

  List<MushafWord> get diffWords => lines
      .expand((line) => line.words)
      .where((word) => word.hasDiffBetweenHafsAndShubah)
      .toList();

  @override
  List<Object?> get props => [pageNumber, juz, primarySurahNumber, lines, diffWordsCount];
}

class AyahDiffSummary extends Equatable {
  final int surahNumber;
  final String surahNameAr;
  final int ayahNumber;
  final int page;
  final int juz;
  final String hafsAyah;
  final String shubahAyah;
  final int diffCount;

  const AyahDiffSummary({
    required this.surahNumber,
    required this.surahNameAr,
    required this.ayahNumber,
    required this.page,
    required this.juz,
    required this.hafsAyah,
    required this.shubahAyah,
    required this.diffCount,
  });

  factory AyahDiffSummary.fromMap(Map<String, dynamic> map) {
    return AyahDiffSummary(
      surahNumber: map['surah_number'] as int,
      surahNameAr: (map['name_ar'] as String?) ?? '',
      ayahNumber: map['ayah_number'] as int,
      page: map['page'] as int,
      juz: map['juz'] as int,
      hafsAyah: map['hafs_ayah'] as String,
      shubahAyah: map['shubah_ayah'] as String,
      diffCount: map['diff_count'] as int,
    );
  }

  @override
  List<Object?> get props => [surahNumber, ayahNumber, page, diffCount];
}
