import 'dart:collection';

import 'package:flutter/material.dart';
import 'package:zad_almumin/config/local/l10n.dart';

/// Core Tajweed rule categories colorized dynamically across all 4 Uthmani
/// Riwayat (Hafs, Shu'bah, Warsh, Qalun) using exact Unicode marks without
/// altering KFGQPC ligatures or 15-line justification metrics.
enum TajweedRule {
  madd,
  ghunnah,
  iqlab,
  ikhfa,
  qalqalah,
  silent;

  Color color({required bool isDark}) {
    if (isDark) {
      switch (this) {
        case TajweedRule.madd:
          return const Color(0xFFFF7A90);
        case TajweedRule.ghunnah:
          return const Color(0xFF5CE0A8);
        case TajweedRule.iqlab:
          return const Color(0xFF64B5F6);
        case TajweedRule.ikhfa:
          return const Color(0xFFFFB74D);
        case TajweedRule.qalqalah:
          return const Color(0xFFCE93D8);
        case TajweedRule.silent:
          return const Color(0xFF8C9298);
      }
    }
    switch (this) {
      case TajweedRule.madd:
        return const Color(0xFFC2185B);
      case TajweedRule.ghunnah:
        return const Color(0xFF0E7A53);
      case TajweedRule.iqlab:
        return const Color(0xFF1565C0);
      case TajweedRule.ikhfa:
        return const Color(0xFFC25B00);
      case TajweedRule.qalqalah:
        return const Color(0xFF7B1FA2);
      case TajweedRule.silent:
        return const Color(0xFF8A8E91);
    }
  }

  String localizedTitle(AppStrings s) {
    switch (this) {
      case TajweedRule.madd:
        return s.tajweedRuleMaddTitle;
      case TajweedRule.ghunnah:
        return s.tajweedRuleGhunnahTitle;
      case TajweedRule.iqlab:
        return s.tajweedRuleIqlabTitle;
      case TajweedRule.ikhfa:
        return s.tajweedRuleIkhfaTitle;
      case TajweedRule.qalqalah:
        return s.tajweedRuleQalqalahTitle;
      case TajweedRule.silent:
        return s.tajweedRuleSilentTitle;
    }
  }

  String localizedDescription(AppStrings s) {
    switch (this) {
      case TajweedRule.madd:
        return s.tajweedRuleMaddDesc;
      case TajweedRule.ghunnah:
        return s.tajweedRuleGhunnahDesc;
      case TajweedRule.iqlab:
        return s.tajweedRuleIqlabDesc;
      case TajweedRule.ikhfa:
        return s.tajweedRuleIkhfaDesc;
      case TajweedRule.qalqalah:
        return s.tajweedRuleQalqalahDesc;
      case TajweedRule.silent:
        return s.tajweedRuleSilentDesc;
    }
  }

  String get exampleWord {
    switch (this) {
      case TajweedRule.madd:
        return 'ٱلسَّمَآءِ';
      case TajweedRule.ghunnah:
        return 'إِنَّ';
      case TajweedRule.iqlab:
        return 'مِنۢ بَعۡدِ';
      case TajweedRule.ikhfa:
        return 'مِن قَبۡلُ';
      case TajweedRule.qalqalah:
        return 'يَدۡخُلُونَ';
      case TajweedRule.silent:
        return 'ٱلشَّمۡسِ';
    }
  }
}

typedef TajweedSpanRun = ({String text, TajweedRule? rule});

class _LetterCluster {
  final int base;
  final String text;
  final String marks;

  const _LetterCluster({
    required this.base,
    required this.text,
    required this.marks,
  });

  bool get hasSukun => marks.contains('\u06E1') || marks.contains('\u0652');
  bool get hasShaddah => marks.contains('\u0651');
  bool get hasMaddah => marks.contains('\u0653') || marks.contains('\u06E4');
  bool get hasIqlabMeem => marks.contains('\u06E2') || marks.contains('\u06ED');
  bool get hasSilentCircle => marks.contains('\u06DF') || marks.contains('\u06E0');
  bool get hasTanween =>
      marks.contains('\u064B') ||
      marks.contains('\u064C') ||
      marks.contains('\u064D') ||
      marks.contains('\u08F0') ||
      marks.contains('\u08F1') ||
      marks.contains('\u08F2');
  bool get hasShortVowel =>
      marks.contains('\u064E') ||
      marks.contains('\u064F') ||
      marks.contains('\u0650') ||
      marks.contains('\u065E');
  bool get isBareNoVowel => !hasShortVowel && !hasTanween && !hasShaddah;
}

/// Pure rule-based Uthmani Tajweed span parser with LRU caching for 120 FPS
/// Mushaf page rendering across Hafs, Shu'bah, Warsh, and Qalun.
class TajweedColorizer {
  TajweedColorizer._();

  static const int _maxCacheEntries = 2048;
  static final LinkedHashMap<String, List<TajweedSpanRun>> _cache =
      LinkedHashMap<String, List<TajweedSpanRun>>();

  static const Set<int> _idghamGhunnahLetters = {
    0x064A, // ي
    0x0646, // ن
    0x0645, // م
    0x0648, // و
  };

  static const Set<int> _ikhfaLetters = {
    0x0635, // ص
    0x0630, // ذ
    0x062B, // ث
    0x0643, // ك
    0x062C, // ج
    0x0634, // ش
    0x0642, // ق
    0x0633, // س
    0x062F, // د
    0x0637, // ط
    0x0632, // ز
    0x0641, // ف
    0x062A, // ت
    0x0636, // ض
    0x0638, // ظ
  };

  static const Set<int> _qalqalahLetters = {
    0x0642, // ق
    0x0637, // ط
    0x0628, // ب
    0x062C, // ج
    0x062F, // د
  };

  static const int _ba = 0x0628;
  static const int _meem = 0x0645;
  static const int _noon = 0x0646;
  static const int _lam = 0x0644;
  static const int _alif = 0x0627;
  static const int _hamzatWasl = 0x0671;

  static bool _isCombiningMark(int codeUnit) {
    return (codeUnit >= 0x064B && codeUnit <= 0x065F) ||
        codeUnit == 0x0670 ||
        (codeUnit >= 0x06D6 && codeUnit <= 0x06DC) ||
        (codeUnit >= 0x06DF && codeUnit <= 0x06E8) ||
        (codeUnit >= 0x06EA && codeUnit <= 0x06ED) ||
        (codeUnit >= 0x08F0 && codeUnit <= 0x08F2);
  }

  static bool _isStopMarkOrInvisible(int codeUnit) {
    return (codeUnit >= 0x06D6 && codeUnit <= 0x06DC) ||
        codeUnit == 0x06DF ||
        codeUnit == 0x06E0 ||
        codeUnit == 0x06E9 ||
        codeUnit == 0x200F ||
        codeUnit == 0x200E ||
        codeUnit == 0x06D2;
  }

  static List<_LetterCluster> _parseClusters(String text) {
    final clusters = <_LetterCluster>[];
    final len = text.length;
    int i = 0;
    while (i < len) {
      final base = text.codeUnitAt(i);
      final start = i;
      i++;
      final marksBuf = StringBuffer();
      while (i < len && _isCombiningMark(text.codeUnitAt(i))) {
        marksBuf.writeCharCode(text.codeUnitAt(i));
        i++;
      }
      clusters.add(
        _LetterCluster(
          base: base,
          text: text.substring(start, i),
          marks: marksBuf.toString(),
        ),
      );
    }
    return clusters;
  }

  static int? _firstLetterBase(String? wordText) {
    if (wordText == null || wordText.isEmpty) return null;
    for (int i = 0; i < wordText.length; i++) {
      final cu = wordText.codeUnitAt(i);
      if (!_isCombiningMark(cu) &&
          !_isStopMarkOrInvisible(cu) &&
          cu != 0x20 &&
          cu != 0x00A0) {
        return cu;
      }
    }
    return null;
  }

  static int? _nextLetterBase(
    List<_LetterCluster> clusters,
    int index,
    int? nextWordFirstLetter,
  ) {
    for (int j = index + 1; j < clusters.length; j++) {
      final b = clusters[j].base;
      if (!_isStopMarkOrInvisible(b) && b != 0x20 && b != 0x00A0) {
        return b;
      }
    }
    return nextWordFirstLetter;
  }

  /// Parses [wordText] into merged runs of `(text, TajweedRule?)`, guaranteeing
  /// that concatenating all run texts reproduces [wordText] verbatim.
  static List<TajweedSpanRun> analyzeWord(
    String wordText, {
    String? nextWordText,
  }) {
    if (wordText.isEmpty) return const [];
    final nextFirst = _firstLetterBase(nextWordText);
    final cacheKey = nextFirst == null ? wordText : '$wordText|$nextFirst';
    final cached = _cache.remove(cacheKey);
    if (cached != null) {
      _cache[cacheKey] = cached;
      return cached;
    }

    final clusters = _parseClusters(wordText);
    final runs = <TajweedSpanRun>[];

    for (int i = 0; i < clusters.length; i++) {
      final c = clusters[i];
      final rule = _classifyCluster(clusters, i, nextFirst);
      if (runs.isNotEmpty && runs.last.rule == rule) {
        final prev = runs.removeLast();
        runs.add((text: '${prev.text}${c.text}', rule: rule));
      } else {
        runs.add((text: c.text, rule: rule));
      }
    }

    if (_cache.length >= _maxCacheEntries) {
      _cache.remove(_cache.keys.first);
    }
    _cache[cacheKey] = runs;
    return runs;
  }

  static TajweedRule? _classifyCluster(
    List<_LetterCluster> clusters,
    int i,
    int? nextWordFirstLetter,
  ) {
    final c = clusters[i];
    final prevBase = i > 0 ? clusters[i - 1].base : null;
    final nextBase = _nextLetterBase(clusters, i, nextWordFirstLetter);

    // 1. Silent letters & Lam Shamsiyyah & mid-word Hamzat al-Wasl
    if (c.hasSilentCircle) return TajweedRule.silent;
    if (c.base == _hamzatWasl && i > 0) return TajweedRule.silent;
    if (c.base == _lam &&
        c.isBareNoVowel &&
        !c.hasSukun &&
        (prevBase == _alif || prevBase == _hamzatWasl) &&
        i + 1 < clusters.length &&
        clusters[i + 1].hasShaddah) {
      return TajweedRule.silent;
    }

    // 2. Madd (explicit maddah mark across all 4 KFGQPC fonts)
    if (c.hasMaddah) return TajweedRule.madd;

    // 3. Iqlab (small meem mark OR noon sakinah/tanween followed by Ba)
    if (c.hasIqlabMeem) return TajweedRule.iqlab;
    if ((c.base == _noon && (c.hasSukun || c.isBareNoVowel) && nextBase == _ba) ||
        (c.hasTanween && nextBase == _ba)) {
      return TajweedRule.iqlab;
    }

    // 4. Ghunnah (shaddah on Noon/Meem, Idgham with Ghunnah, Meem+Meem)
    if ((c.base == _noon || c.base == _meem) && c.hasShaddah) {
      return TajweedRule.ghunnah;
    }
    if (c.base == _noon &&
        (c.hasSukun || c.isBareNoVowel) &&
        nextBase != null &&
        _idghamGhunnahLetters.contains(nextBase)) {
      // Only cross-word or non-root Idgham (skip classic Izhar Mutlaq: دنيا، بنيان، صنوان، قنوان)
      return TajweedRule.ghunnah;
    }
    if (c.hasTanween &&
        nextBase != null &&
        _idghamGhunnahLetters.contains(nextBase)) {
      return TajweedRule.ghunnah;
    }
    if (c.base == _meem &&
        !c.hasSukun &&
        c.isBareNoVowel &&
        nextBase == _meem) {
      return TajweedRule.ghunnah;
    }

    // 5. Ikhfa (Haqiqi on bare/sakin Noon or Tanween, Shafawi on bare Meem before Ba)
    if ((c.base == _noon && (c.hasSukun || c.isBareNoVowel)) || c.hasTanween) {
      if (nextBase != null && _ikhfaLetters.contains(nextBase)) {
        return TajweedRule.ikhfa;
      }
    }
    if (c.base == _meem &&
        !c.hasSukun &&
        c.isBareNoVowel &&
        nextBase == _ba) {
      return TajweedRule.ikhfa;
    }

    // 6. Qalqalah (silent Qaf/Ta/Ba/Jim/Dal)
    if (_qalqalahLetters.contains(c.base) && c.hasSukun) {
      return TajweedRule.qalqalah;
    }

    return null;
  }

  /// Builds a colorized [TextSpan] for [wordText] preserving fontFamily,
  /// fontSize, height, and shadows identically across runs so Arabic joining
  /// and 15-line page justification remain pixel-identical.
  static TextSpan buildWordSpan({
    required String wordText,
    String? nextWordText,
    required TextStyle baseStyle,
    required bool isDark,
    String trailingText = '',
  }) {
    final runs = analyzeWord(wordText, nextWordText: nextWordText);
    if (runs.isEmpty) {
      return TextSpan(text: '$wordText$trailingText', style: baseStyle);
    }

    final children = <TextSpan>[];
    for (final run in runs) {
      children.add(
        TextSpan(
          text: run.text,
          style: run.rule == null
              ? baseStyle
              : baseStyle.copyWith(color: run.rule!.color(isDark: isDark)),
        ),
      );
    }
    if (trailingText.isNotEmpty) {
      children.add(TextSpan(text: trailingText, style: baseStyle));
    }
    return TextSpan(children: children);
  }
}
