import 'package:zad_almumin/config/local/l10n.dart';

import '../entities/mushaf_page_layout.dart';
import '../entities/qiraah_riwayah.dart';

/// Resolves a scholarly, deterministic Tawjeeh (phonetic/linguistic explanation)
/// for ANY of the 6 supported Riwayah pairs.
///
/// Priority:
/// 1. Verified DB note (`pronunciation_note` for Hafs↔Shu'bah, `warsh_qalun_note` for Warsh↔Qalun).
/// 2. Deterministic Unicode-marker analysis (Taqlil/Imalah, Tashil, Ibdal, Madd,
///    Silat Mim al-Jam', Letters vs Harakat) across cross-Imam pairs.
class QiraatTawjeehResolver {
  QiraatTawjeehResolver._();

  static final RegExp _stripMarks = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED\u0640\u08F0-\u08F2\u200E\u200F]',
  );

  static String? resolve({
    required MushafWord word,
    required QiraahRiwayah active,
    required QiraahRiwayah compare,
    required AppStrings s,
  }) {
    if (active == compare || word.isAyahEnd) return null;

    // 1. Prefer verified SQLite scholarly notes when available.
    final dbNote = word.noteForPair(active, compare);
    if (dbNote != null && dbNote.trim().isNotEmpty) {
      return dbNote.trim();
    }

    final activeWord = word.textFor(active);
    final compareWord = word.textFor(compare);
    if (activeWord.isEmpty || compareWord.isEmpty || activeWord == compareWord) {
      return null;
    }

    final activeName = RiwayahCatalog.byType(active).localizedShortLabel(s);
    final compareName = RiwayahCatalog.byType(compare).localizedShortLabel(s);

    // 2. Taqlil / Imalah dot markers (\u06EA diamond/below-dot in Warsh, \u065C in Shu'bah)
    final aImalah = activeWord.contains('\u06EA') || activeWord.contains('\u065C');
    final cImalah = compareWord.contains('\u06EA') || compareWord.contains('\u065C');
    if (aImalah != cImalah) {
      return aImalah
          ? s.quranTawjeehTaqlilImalah(activeName, activeWord, compareName, compareWord)
          : s.quranTawjeehTaqlilImalah(compareName, compareWord, activeName, activeWord);
    }

    // 3. Tashil hollow circle (\u06EC)
    final aTashil = activeWord.contains('\u06EC');
    final cTashil = compareWord.contains('\u06EC');
    if (aTashil != cTashil) {
      return aTashil
          ? s.quranTawjeehTashil(activeName, activeWord, compareName, compareWord)
          : s.quranTawjeehTashil(compareName, compareWord, activeName, activeWord);
    }

    // 4. Ibdal al-Hamz (e.g. يُومِنُونَ vs يُؤْمِنُونَ)
    final aHasHamzChair = activeWord.contains('ؤ') ||
        activeWord.contains('ئ') ||
        activeWord.contains('ء');
    final cHasHamzChair = compareWord.contains('ؤ') ||
        compareWord.contains('ئ') ||
        compareWord.contains('ء');
    if (aHasHamzChair != cHasHamzChair &&
        activeWord.contains('و') == compareWord.contains('و')) {
      return !aHasHamzChair
          ? s.quranTawjeehIbdalHamz(activeName, activeWord, compareName, compareWord)
          : s.quranTawjeehIbdalHamz(compareName, compareWord, activeName, activeWord);
    }

    // 5. Madd elongation marker difference (\u0653 or \u06E4)
    final aMadd = activeWord.contains('\u0653') || activeWord.contains('\u06E4');
    final cMadd = compareWord.contains('\u0653') || compareWord.contains('\u06E4');
    if (aMadd != cMadd) {
      return aMadd
          ? s.quranTawjeehMadd(activeName, activeWord, compareName, compareWord)
          : s.quranTawjeehMadd(compareName, compareWord, activeName, activeWord);
    }

    // 6. Silat Mim al-Jam' (plural meem ending with dammah + small waw \u06E5)
    final aSilat = activeWord.endsWith('مُ\u06E5') ||
        activeWord.contains('مُ\u06E5') ||
        activeWord.endsWith('مُوْ');
    final cSilat = compareWord.endsWith('مُ\u06E5') ||
        compareWord.contains('مُ\u06E5') ||
        compareWord.endsWith('مُوْ');
    if (aSilat != cSilat) {
      return aSilat
          ? s.quranTawjeehSilatMim(activeName, activeWord, compareName, compareWord)
          : s.quranTawjeehSilatMim(compareName, compareWord, activeName, activeWord);
    }

    // 7. Letter/form difference vs vowelization/assimilation difference
    final aBare = activeWord
        .replaceAll(_stripMarks, '')
        .replaceAll('ٱ', 'ا')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا');
    final cBare = compareWord
        .replaceAll(_stripMarks, '')
        .replaceAll('ٱ', 'ا')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا');

    if (aBare != cBare || word.diffCategory == WordDiffCategory.letters) {
      return s.quranTawjeehLetters(activeName, activeWord, compareName, compareWord);
    }

    return s.quranTawjeehHarakat(activeName, activeWord, compareName, compareWord);
  }
}
