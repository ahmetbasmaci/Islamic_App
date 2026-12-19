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

    final tokens = QiraatDiffHighlighter.tokenize(text);
    final otherTokens = QiraatDiffHighlighter.tokenize(counterpartText);
    final diffIndices = QiraatDiffHighlighter.computeDiffIndices(
      tokens,
      otherTokens,
    ).firstDiffIndices;

    final spans = <InlineSpan>[];
    for (int i = 0; i < tokens.length; i++) {
      final token = tokens[i];
      final isDiff = diffIndices.contains(i);

      if (isDiff) {
        spans.add(
          WidgetSpan(
            alignment: PlaceholderAlignment.baseline,
            baseline: TextBaseline.alphabetic,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
              decoration: BoxDecoration(
                color: diffBg,
                borderRadius: BorderRadius.circular(6),
                border: Border(
                  bottom: BorderSide(
                    color: diffAccent.withValues(alpha: 0.8),
                    width: 1.5,
                  ),
                ),
              ),
              child: Text(
                token,
                textDirection: TextDirection.rtl,
                style: baseStyle.copyWith(
                  color: diffAccent,
                  height: 1.35,
                ),
              ),
            ),
          ),
        );
      } else {
        spans.add(TextSpan(text: token, style: baseStyle));
      }

      if (i < tokens.length - 1) {
        spans.add(TextSpan(text: ' ', style: baseStyle));
      }
    }

    return Text.rich(
      TextSpan(children: spans),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.right,
    );
  }
}
