import 'package:equatable/equatable.dart';
import 'package:zad_almumin/config/local/l10n.dart';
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

  String localizedLabel(AppStrings s) {
    switch (this) {
      case WordDiffCategory.letters:
        return s.quranDiffCategoryLetters;
      case WordDiffCategory.harakat:
        return s.quranDiffCategoryHarakat;
      case WordDiffCategory.imalahMark:
        return s.quranDiffCategoryImalah;
    }
  }

  String get arabicLabel {
    try {
      return localizedLabel(AppStrings.current);
    } catch (_) {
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
  final String? warshText;
  final String? qalunText;
  final int diffMask;
  final WordDiffCategory? diffCategory;
  final String? pronunciationNote;
  final String? warshQalunNote;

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
    this.warshText,
    this.qalunText,
    this.diffMask = 0,
    this.diffCategory,
    this.pronunciationNote,
    this.warshQalunNote,
  });

  /// Checks whether this word differs between ANY two Riwayat in real time.
  bool hasDiffBetween(QiraahRiwayah a, QiraahRiwayah b) {
    if (isAyahEnd || a == b) return false;
    final bit = RiwayahCatalog.diffBitFor(a, b);
    if (diffMask > 0) {
      return (diffMask & bit) != 0;
    }
    if (bit == RiwayahCatalog.diffBitHafsShubah) {
      return shubahText != null && shubahText != hafsText;
    }
    return false;
  }

  /// Backward-compatible shorthand for Hafs vs Shu'bah comparison.
  bool get hasDiffBetweenHafsAndShubah =>
      hasDiffBetween(QiraahRiwayah.hafsAsim, QiraahRiwayah.shubahAsim);

  String textFor(QiraahRiwayah riwayah) {
    switch (riwayah) {
      case QiraahRiwayah.hafsAsim:
        return hafsText;
      case QiraahRiwayah.shubahAsim:
        return shubahText ?? hafsText;
      case QiraahRiwayah.warshNafi:
        return warshText ?? hafsText;
      case QiraahRiwayah.qalunNafi:
        return qalunText ?? warshText ?? hafsText;
    }
  }

  String counterpartTextFor(
    QiraahRiwayah activeRiwayah, {
    QiraahRiwayah? compareRiwayah,
  }) {
    final target = compareRiwayah ?? RiwayahCatalog.byType(activeRiwayah).counterpart;
    return textFor(target);
  }

  String? noteForPair(QiraahRiwayah a, QiraahRiwayah b) {
    final bit = RiwayahCatalog.diffBitFor(a, b);
    if (bit == RiwayahCatalog.diffBitHafsShubah) {
      return pronunciationNote;
    }
    if (bit == RiwayahCatalog.diffBitWarshQalun) {
      return warshQalunNote;
    }
    return null;
  }

  factory MushafWord.fromMap(Map<String, dynamic> map) {
    final shubah = map['shubah_text'] as String?;
    final rawMask = map['diff_mask'] as int?;
    final computedMask = rawMask ?? ((shubah != null && (map['is_ayah_end'] as int) != 1) ? 1 : 0);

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
      shubahText: shubah,
      warshText: map['warsh_text'] as String?,
      qalunText: map['qalun_text'] as String?,
      diffMask: computedMask,
      diffCategory: WordDiffCategory.fromDb(map['diff_category'] as String?),
      pronunciationNote: map['pronunciation_note'] as String?,
      warshQalunNote: map['warsh_qalun_note'] as String?,
    );
  }

  @override
  List<Object?> get props => [
        id,
        page,
        lineNumber,
        surahNumber,
        ayahNumber,
        wordIndexInAyah,
        diffMask,
      ];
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

  int diffCountForPair(QiraahRiwayah a, QiraahRiwayah b) {
    int count = 0;
    for (final line in lines) {
      for (final w in line.words) {
        if (w.hasDiffBetween(a, b)) count++;
      }
    }
    return count;
  }

  List<MushafWord> diffWordsForPair(QiraahRiwayah a, QiraahRiwayah b) {
    return lines
        .expand((line) => line.words)
        .where((word) => word.hasDiffBetween(a, b))
        .toList();
  }

  List<MushafWord> get diffWords =>
      diffWordsForPair(QiraahRiwayah.hafsAsim, QiraahRiwayah.shubahAsim);

  /// Computes `(minWordIndex, maxWordIndex)` per `"surah:ayah"` on this page
  /// so `MemorizationMaskMode.showFirstWordOnly` and `hideAyahEndings` run in O(1).
  Map<String, ({int minIdx, int maxIdx})> get ayahWordIndexBounds {
    final bounds = <String, ({int minIdx, int maxIdx})>{};
    for (final line in lines) {
      for (final w in line.words) {
        if (w.isAyahEnd) continue;
        final key = '${w.surahNumber}:${w.ayahNumber}';
        final cur = bounds[key];
        if (cur == null) {
          bounds[key] = (minIdx: w.wordIndexInAyah, maxIdx: w.wordIndexInAyah);
        } else {
          final nextMin = w.wordIndexInAyah < cur.minIdx ? w.wordIndexInAyah : cur.minIdx;
          final nextMax = w.wordIndexInAyah > cur.maxIdx ? w.wordIndexInAyah : cur.maxIdx;
          if (nextMin != cur.minIdx || nextMax != cur.maxIdx) {
            bounds[key] = (minIdx: nextMin, maxIdx: nextMax);
          }
        }
      }
    }
    return bounds;
  }

  @override
  List<Object?> get props => [pageNumber, juz, primarySurahNumber, lines, diffWordsCount];
}

class AyahDiffSummary extends Equatable {
  final int surahNumber;
  final String surahNameAr;
  final int ayahNumber;
  final int page;
  final int juz;
  final String primaryAyah;
  final String secondaryAyah;
  final QiraahRiwayah primaryRiwayah;
  final QiraahRiwayah secondaryRiwayah;
  final int diffCount;

  const AyahDiffSummary({
    required this.surahNumber,
    required this.surahNameAr,
    required this.ayahNumber,
    required this.page,
    required this.juz,
    required String hafsAyah,
    required String shubahAyah,
    this.primaryRiwayah = QiraahRiwayah.hafsAsim,
    this.secondaryRiwayah = QiraahRiwayah.shubahAsim,
    required this.diffCount,
  })  : primaryAyah = hafsAyah,
        secondaryAyah = shubahAyah;

  const AyahDiffSummary.pair({
    required this.surahNumber,
    required this.surahNameAr,
    required this.ayahNumber,
    required this.page,
    required this.juz,
    required this.primaryAyah,
    required this.secondaryAyah,
    required this.primaryRiwayah,
    required this.secondaryRiwayah,
    required this.diffCount,
  });

  String get hafsAyah => primaryAyah;
  String get shubahAyah => secondaryAyah;

  factory AyahDiffSummary.fromMap(
    Map<String, dynamic> map, {
    QiraahRiwayah primaryRiwayah = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondaryRiwayah = QiraahRiwayah.shubahAsim,
  }) {
    return AyahDiffSummary.pair(
      surahNumber: map['surah_number'] as int,
      surahNameAr: (map['name_ar'] as String?) ?? '',
      ayahNumber: map['ayah_number'] as int,
      page: map['page'] as int,
      juz: map['juz'] as int,
      primaryAyah: (map['primary_ayah'] ?? map['hafs_ayah'] ?? '') as String,
      secondaryAyah: (map['secondary_ayah'] ?? map['shubah_ayah'] ?? '') as String,
      primaryRiwayah: primaryRiwayah,
      secondaryRiwayah: secondaryRiwayah,
      diffCount: map['diff_count'] as int,
    );
  }

  @override
  List<Object?> get props => [
        surahNumber,
        ayahNumber,
        page,
        diffCount,
        primaryRiwayah,
        secondaryRiwayah,
      ];
}

class SurahDiffGroup extends Equatable {
  final int surahNumber;
  final String surahNameAr;
  final int startPage;
  final int diffWordsCount;

  const SurahDiffGroup({
    required this.surahNumber,
    required this.surahNameAr,
    required this.startPage,
    required this.diffWordsCount,
  });

  factory SurahDiffGroup.fromMap(Map<String, dynamic> map) {
    return SurahDiffGroup(
      surahNumber: map['surah_number'] as int,
      surahNameAr: (map['name_ar'] as String?) ?? '',
      startPage: (map['start_page'] as int?) ?? 1,
      diffWordsCount: (map['diff_words_count'] as int?) ?? 0,
    );
  }

  @override
  List<Object?> get props => [surahNumber, diffWordsCount];
}

class WordDiffEntry extends Equatable {
  final int id;
  final int surahNumber;
  final String surahNameAr;
  final int ayahNumber;
  final int page;
  final String primaryWord;
  final String secondaryWord;
  final QiraahRiwayah primaryRiwayah;
  final QiraahRiwayah secondaryRiwayah;
  final WordDiffCategory? diffCategory;
  final String pronunciationNote;

  const WordDiffEntry({
    required this.id,
    required this.surahNumber,
    required this.surahNameAr,
    required this.ayahNumber,
    required this.page,
    required String hafsWord,
    required String shubahWord,
    this.primaryRiwayah = QiraahRiwayah.hafsAsim,
    this.secondaryRiwayah = QiraahRiwayah.shubahAsim,
    this.diffCategory,
    required this.pronunciationNote,
  })  : primaryWord = hafsWord,
        secondaryWord = shubahWord;

  const WordDiffEntry.pair({
    required this.id,
    required this.surahNumber,
    required this.surahNameAr,
    required this.ayahNumber,
    required this.page,
    required this.primaryWord,
    required this.secondaryWord,
    required this.primaryRiwayah,
    required this.secondaryRiwayah,
    this.diffCategory,
    required this.pronunciationNote,
  });

  String get hafsWord => primaryWord;
  String get shubahWord => secondaryWord;

  factory WordDiffEntry.fromMap(
    Map<String, dynamic> map, {
    QiraahRiwayah primaryRiwayah = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondaryRiwayah = QiraahRiwayah.shubahAsim,
  }) {
    final pWord = (map['primary_word'] ?? map['hafs_text'] ?? '') as String;
    final sWord = (map['secondary_word'] ?? map['shubah_text'] ?? pWord) as String;
    final note = (map['pair_note'] ?? map['pronunciation_note'] ?? '') as String;
    return WordDiffEntry.pair(
      id: map['id'] as int,
      surahNumber: map['surah_number'] as int,
      surahNameAr: (map['name_ar'] as String?) ?? '',
      ayahNumber: map['ayah_number'] as int,
      page: map['page'] as int,
      primaryWord: pWord,
      secondaryWord: sWord,
      primaryRiwayah: primaryRiwayah,
      secondaryRiwayah: secondaryRiwayah,
      diffCategory: WordDiffCategory.fromDb(map['diff_category'] as String?),
      pronunciationNote: note,
    );
  }

  @override
  List<Object?> get props => [
        id,
        surahNumber,
        ayahNumber,
        primaryWord,
        secondaryWord,
        primaryRiwayah,
        secondaryRiwayah,
      ];
}
