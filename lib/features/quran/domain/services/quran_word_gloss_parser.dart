/// Represents an authentic word or short-phrase meaning extracted from the
/// bundled classical Tafsir Al-Jalalayn (`tafseer_muyassar` table).
class WordGlossEntry {
  final String phrase;
  final String meaning;

  const WordGlossEntry({
    required this.phrase,
    required this.meaning,
  });
}

/// Parses `«phrase» meaning` glosses from bundled Tafsir Al-Jalalayn and
/// matches tapped Uthmani words accurately (expanding dagger alif `\u0670`
/// so forms like `ٱلۡكِتَٰبُ` match `الكتاب` and `بِٱلۡغَيۡبِ` matches `بالغيب`).
class QuranWordGlossParser {
  QuranWordGlossParser._();

  static final RegExp _glossPattern = RegExp(r'«([^»]{2,65})»\s*([^«]{2,220})');
  static final RegExp _stripMarks = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED\u0640\u08F0-\u08F2\u200E\u200F]',
  );

  /// Normalizes Arabic text for fuzzy word-to-gloss lookup.
  /// When [expandDaggerAlif] is true, `\u0670` becomes `ا` (`مَٰلِكِ` -> `مالك`).
  static String normalizeWord(String raw, {bool expandDaggerAlif = true}) {
    var out = raw.replaceAll(_stripMarks, '');
    out = expandDaggerAlif
        ? out.replaceAll('\u0670', 'ا')
        : out.replaceAll('\u0670', '');
    out = out
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll(RegExp(r'[^\u0621-\u064A\s]'), ' ');
    return out.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Extracts all clean `«phrase» meaning` pairs from a Tafsir Al-Jalalayn string.
  static List<WordGlossEntry> extractAllGlosses(String tafseerText) {
    if (tafseerText.isEmpty) return const [];
    final entries = <WordGlossEntry>[];
    for (final m in _glossPattern.allMatches(tafseerText)) {
      final phrase = (m.group(1) ?? '').trim();
      var meaning = (m.group(2) ?? '').trim();
      // Trim trailing connective punctuation or stray sentence fragments
      meaning = meaning.replaceAll(RegExp(r'^[:،؛\-\s]+'), '').trim();
      if (phrase.isEmpty || meaning.length < 2) continue;
      entries.add(WordGlossEntry(phrase: phrase, meaning: meaning));
    }
    return entries;
  }

  /// Finds the best authentic gloss explaining [uthmaniWord] inside [tafseerText].
  /// Returns `null` when no clear matching phrase gloss exists.
  static WordGlossEntry? findGlossForWord(
    String uthmaniWord,
    String tafseerText,
  ) {
    if (uthmaniWord.trim().isEmpty || tafseerText.trim().isEmpty) return null;
    final candidates = <String>{
      normalizeWord(uthmaniWord, expandDaggerAlif: true),
      normalizeWord(uthmaniWord, expandDaggerAlif: false),
    }..removeWhere((s) => s.length < 2);

    if (candidates.isEmpty) return null;

    // Also allow stripping single leading conjunction/preposition (و، ف، ب، ل، ك)
    final expanded = <String>{...candidates};
    for (final c in candidates) {
      if (c.length >= 4 &&
          (c.startsWith('و') ||
              c.startsWith('ف') ||
              c.startsWith('ب') ||
              c.startsWith('ل'))) {
        expanded.add(c.substring(1));
      }
      if (c.length >= 5 && c.startsWith('ال')) {
        expanded.add(c.substring(2));
      }
    }

    final glosses = extractAllGlosses(tafseerText);
    WordGlossEntry? bestPartial;

    for (final entry in glosses) {
      final pNorm = normalizeWord(entry.phrase, expandDaggerAlif: true);
      final pTokens = pNorm.split(' ').where((t) => t.isNotEmpty).toList();
      if (pTokens.isEmpty) continue;

      // 1. Exact single-word phrase match (highest precision)
      if (pTokens.length == 1 && expanded.contains(pTokens.first)) {
        return entry;
      }

      // 2. Token match inside a short phrase (prefer shorter phrases)
      if (pTokens.any((t) => candidates.contains(t))) {
        if (bestPartial == null ||
            entry.phrase.length < bestPartial.phrase.length) {
          bestPartial = entry;
        }
      }
    }

    if (bestPartial != null) return bestPartial;

    // 3. Fallback: match after stripping single prefix from phrase tokens
    for (final entry in glosses) {
      final pNorm = normalizeWord(entry.phrase, expandDaggerAlif: true);
      final pTokens = pNorm.split(' ').where((t) => t.isNotEmpty).toList();
      for (final tok in pTokens) {
        final bareTok = (tok.length >= 4 &&
                (tok.startsWith('و') || tok.startsWith('ف')))
            ? tok.substring(1)
            : tok;
        if (expanded.contains(tok) || expanded.contains(bareTok)) {
          if (bestPartial == null ||
              entry.phrase.length < bestPartial.phrase.length) {
            bestPartial = entry;
          }
        }
      }
    }

    return bestPartial;
  }
}
