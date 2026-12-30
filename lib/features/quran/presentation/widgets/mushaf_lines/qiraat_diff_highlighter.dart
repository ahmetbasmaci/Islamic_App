import 'package:flutter/material.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

class QiraatWordDiffPair {
  final String firstWord;
  final String secondWord;

  const QiraatWordDiffPair({
    required this.firstWord,
    required this.secondWord,
  });
}

/// Word-level LCS diff utility & widget for highlighting differing words
/// between two Qiraat/Riwayah versions of an ayah with the same visual style
/// used on the Mushaf page (without breaking Arabic cursive ligatures).
class QiraatDiffHighlighter {
  QiraatDiffHighlighter._();

  static final RegExp _splitPattern = RegExp(r'[\s\u00A0]+');

  static List<String> tokenize(String text) {
    return text
        .trim()
        .split(_splitPattern)
        .where((token) => token.isNotEmpty)
        .toList();
  }

  /// Returns the indices of differing tokens in [firstTokens] and [secondTokens]
  /// using Longest Common Subsequence alignment.
  static ({Set<int> firstDiffIndices, Set<int> secondDiffIndices}) computeDiffIndices(
    List<String> firstTokens,
    List<String> secondTokens,
  ) {
    final m = firstTokens.length;
    final n = secondTokens.length;

    final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));
    for (int i = m - 1; i >= 0; i--) {
      for (int j = n - 1; j >= 0; j--) {
        if (firstTokens[i] == secondTokens[j]) {
          dp[i][j] = dp[i + 1][j + 1] + 1;
        } else {
          dp[i][j] = dp[i + 1][j] >= dp[i][j + 1] ? dp[i + 1][j] : dp[i][j + 1];
        }
      }
    }

    final matchedFirst = <int>{};
    final matchedSecond = <int>{};
    int i = 0;
    int j = 0;
    while (i < m && j < n) {
      if (firstTokens[i] == secondTokens[j]) {
        matchedFirst.add(i);
        matchedSecond.add(j);
        i++;
        j++;
      } else if (dp[i + 1][j] >= dp[i][j + 1]) {
        i++;
      } else {
        j++;
      }
    }

    final firstDiffs = <int>{
      for (int idx = 0; idx < m; idx++)
        if (!matchedFirst.contains(idx)) idx,
    };
    final secondDiffs = <int>{
      for (int idx = 0; idx < n; idx++)
        if (!matchedSecond.contains(idx)) idx,
    };

    return (firstDiffIndices: firstDiffs, secondDiffIndices: secondDiffs);
  }

  /// Extracts ordered pairs of differing word chunks between [firstText] and [secondText].
  static List<QiraatWordDiffPair> extractDiffPairs(String firstText, String secondText) {
    final firstTokens = tokenize(firstText);
    final secondTokens = tokenize(secondText);
    final result = computeDiffIndices(firstTokens, secondTokens);

    final firstOrdered = result.firstDiffIndices.toList()..sort();
    final secondOrdered = result.secondDiffIndices.toList()..sort();

    List<String> groupContiguous(List<int> indices, List<String> tokens) {
      if (indices.isEmpty) return const [];
      final groups = <String>[];
      final buffer = <String>[tokens[indices.first]];
      for (int k = 1; k < indices.length; k++) {
        if (indices[k] == indices[k - 1] + 1) {
          buffer.add(tokens[indices[k]]);
        } else {
          groups.add(buffer.join(' '));
          buffer
            ..clear()
            ..add(tokens[indices[k]]);
        }
      }
      groups.add(buffer.join(' '));
      return groups;
    }

    final firstGroups = groupContiguous(firstOrdered, firstTokens);
    final secondGroups = groupContiguous(secondOrdered, secondTokens);
    final count = firstGroups.length > secondGroups.length
        ? firstGroups.length
        : secondGroups.length;

    return List.generate(count, (idx) {
      return QiraatWordDiffPair(
        firstWord: idx < firstGroups.length ? firstGroups[idx] : '',
        secondWord: idx < secondGroups.length ? secondGroups[idx] : '',
      );
    });
  }
}

class QiraatDiffHighlightedText extends StatelessWidget {
  final String text;
  final String counterpartText;
  final String fontFamily;
  final double fontSize;
  final double height;
  final Color? highlightColor;

  const QiraatDiffHighlightedText({
    super.key,
    required this.text,
    required this.counterpartText,
    required this.fontFamily,
    this.fontSize = 19,
    this.height = 1.75,
    this.highlightColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDark;
    final diffAccent =
        highlightColor ?? (isDark ? const Color(0xFFE07A7A) : const Color(0xFF9E2A2B));
    final diffBg = diffAccent.withValues(alpha: isDark ? 0.24 : 0.12);
    final baseColor = isDark ? const Color(0xFFECE8DD) : const Color(0xFF1A1A1A);

    final baseStyle = TextStyle(
      fontFamily: fontFamily,
      fontSize: fontSize,
      height: height,
      color: baseColor,
    );

    final diffStyle = baseStyle.copyWith(
      color: diffAccent,
      backgroundColor: diffBg,
      decoration: TextDecoration.underline,
      decorationColor: diffAccent.withValues(alpha: 0.78),
      decorationThickness: 1.5,
    );

    final tokens = QiraatDiffHighlighter.tokenize(text);
    final otherTokens = QiraatDiffHighlighter.tokenize(counterpartText);
    final diffIndices = QiraatDiffHighlighter.computeDiffIndices(
      tokens,
      otherTokens,
    ).firstDiffIndices;

    // Use pure TextSpan runs (ZERO WidgetSpan placeholders) so Flutter's
    // ICU/HarfBuzz Arabic RTL BiDi engine never reverses consecutive
    // highlighted words inside Mutashabihat or Qira'at comparison views.
    final spans = <InlineSpan>[];
    int i = 0;
    while (i < tokens.length) {
      final isDiff = diffIndices.contains(i);
      final buf = StringBuffer(tokens[i]);
      int j = i + 1;
      while (j < tokens.length && diffIndices.contains(j) == isDiff) {
        buf.write(' ');
        buf.write(tokens[j]);
        j++;
      }
      spans.add(TextSpan(text: buf.toString(), style: isDiff ? diffStyle : baseStyle));
      if (j < tokens.length) {
        spans.add(TextSpan(text: ' ', style: baseStyle));
      }
      i = j;
    }

    return Text.rich(
      TextSpan(children: spans),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.right,
    );
  }
}
