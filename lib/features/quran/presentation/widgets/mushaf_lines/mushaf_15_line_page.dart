import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

import '../../../quran.dart';
import 'mushaf_riwayah_picker_sheet.dart';

/// Immutable typography metrics shared identically by every ayah line on a Mushaf page.
class MushafUniformPageMetrics {
  final double fontSize;
  final double scaleY;

  const MushafUniformPageMetrics({
    required this.fontSize,
    required this.scaleY,
  });

  @override
  bool operator ==(Object other) =>
      other is MushafUniformPageMetrics &&
      fontSize == other.fontSize &&
      scaleY == other.scaleY;

  @override
  int get hashCode => Object.hash(fontSize, scaleY);
}

/// High-performance 15-line Madinah Mushaf page renderer (Ayah-app style).
/// Optimized for 120 FPS swiping:
/// - Synchronous cache reads + RepaintBoundary per page
/// - Strict BlocBuilder `buildWhen` scoping to this page only
/// - Single LayoutBuilder per page (not per line)
/// - Line-level RTL hit-testing (15 GestureDetectors instead of ~200 per page)
class Mushaf15LinePage extends StatefulWidget {
  final int page;

  const Mushaf15LinePage({super.key, required this.page});

  static final Map<String, MushafUniformPageMetrics> _uniformLayoutCache =
      <String, MushafUniformPageMetrics>{};
  static const int _maxFontCacheEntries = 96;

  /// Computes a single font size and vertical calligraphic scale shared across
  /// ALL ayah lines on a page by measuring each individual word (no phantom
  /// space characters) so `Row(spaceBetween)` fills the full width uniformly.
  @visibleForTesting
  static MushafUniformPageMetrics computeUniformPageMetrics({
    required MushafPageLayout layout,
    required QiraahRiwayah activeRiwayah,
    QiraahRiwayah? compareRiwayah,
    required String activeFont,
    required bool showDiffs,
    required double lineMaxWidth,
    required double frameMaxHeight,
    required bool isOpeningPage,
  }) {
    if (lineMaxWidth <= 0 || frameMaxHeight <= 0) {
      return const MushafUniformPageMetrics(fontSize: 19.0, scaleY: 1.0);
    }

    final resolvedCompare =
        compareRiwayah ?? RiwayahCatalog.byType(activeRiwayah).counterpart;
    final cacheKey =
        '${layout.pageNumber}_${activeRiwayah.name}_${resolvedCompare.name}_${showDiffs ? 1 : 0}_${lineMaxWidth.round()}_${frameMaxHeight.round()}';
    final cached = _uniformLayoutCache[cacheKey];
    if (cached != null) return cached;

    const double refSize = 24.0;
    final refStyle = TextStyle(fontFamily: activeFont, fontSize: refSize);
    final painter = TextPainter(
      textDirection: TextDirection.rtl,
      textScaler: TextScaler.noScaling,
      maxLines: 1,
    );

    double widthFit = double.infinity;
    for (int idx = 0; idx < layout.lines.length; idx++) {
      final line = layout.lines[idx];
      if (line.lineType != MushafLineType.ayah || line.words.isEmpty) continue;
      final isLastLineBeforeNextSurah = (idx + 1 < layout.lines.length &&
              layout.lines[idx + 1].lineType == MushafLineType.surahHeader) ||
          (layout.pageNumber == 604 && idx == layout.lines.length - 1);
      final isShortLine =
          line.isCentered || (isLastLineBeforeNextSurah && line.words.length <= 4);

      double sumWordsWidth = 0.0;
      int visibleDiffCount = 0;
      int nonEmptyCount = 0;
      for (final word in line.words) {
        final wText = word.textFor(activeRiwayah);
        if (wText.isEmpty) continue;
        nonEmptyCount++;
        painter.text = TextSpan(
          text: wText,
          style: refStyle,
        );
        painter.layout();
        sumWordsWidth += painter.width;
        if (showDiffs && word.hasDiffBetween(activeRiwayah, resolvedCompare)) {
          visibleDiffCount++;
        }
      }
      if (sumWordsWidth <= 0) continue;

      final minGap = isShortLine ? 5.0 : 2.2;
      final fixedOverhead = math.max(0, nonEmptyCount - 1) * minGap +
          (visibleDiffCount * 4.5) +
          2.0;
      final availableForWords = math.max(1.0, lineMaxWidth - fixedOverhead);
      final lineFit = refSize * (availableForWords / sumWordsWidth);
      if (lineFit < widthFit) {
        widthFit = lineFit;
      }
    }
    painter.dispose();

    if (!widthFit.isFinite) {
      widthFit = 21.0;
    }

    final double uniformSize;
    final double uniformScaleY;
    if (isOpeningPage) {
      uniformSize = math.min(widthFit, 27.0).clamp(18.0, 27.0);
      uniformScaleY = 1.0;
    } else {
      final lineSlots = math.max(layout.lines.length, 15);
      final slotHeight = frameMaxHeight / lineSlots;
      final heightFit = slotHeight / 1.78;
      uniformSize = math.min(widthFit, heightFit).clamp(14.5, 28.0);
      uniformScaleY = (slotHeight / (uniformSize * 1.88)).clamp(1.0, 1.15);
    }

    final metrics = MushafUniformPageMetrics(
      fontSize: uniformSize,
      scaleY: uniformScaleY,
    );
    if (_uniformLayoutCache.length >= _maxFontCacheEntries) {
      _uniformLayoutCache.remove(_uniformLayoutCache.keys.first);
    }
    _uniformLayoutCache[cacheKey] = metrics;
    return metrics;
  }

  @override
  State<Mushaf15LinePage> createState() => _Mushaf15LinePageState();
}

class _Mushaf15LinePageState extends State<Mushaf15LinePage> {

  @override
  void initState() {
    super.initState();
    final cubit = context.read<MushafQiraatCubit>();
    if (cubit.getCachedPageSync(widget.page) == null) {
      cubit.ensurePageLoaded(widget.page);
    } else {
      // Trigger neighbor prefetch without rebuilding current page
      cubit.ensurePageLoaded(widget.page);
    }
  }

  @override
  void didUpdateWidget(covariant Mushaf15LinePage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page) {
      context.read<MushafQiraatCubit>().ensurePageLoaded(widget.page);
    }
  }

  @override
  Widget build(BuildContext context) {
    final systemIsDark = context.isDark;

    return BlocBuilder<MushafQiraatCubit, MushafQiraatState>(
      buildWhen: (prev, curr) =>
          prev.loadedPages[widget.page] != curr.loadedPages[widget.page] ||
          prev.activeRiwayah != curr.activeRiwayah ||
          prev.compareRiwayah != curr.compareRiwayah ||
          prev.paperTheme != curr.paperTheme ||
          prev.largeTextMode != curr.largeTextMode ||
          prev.showDiffsWithCounterpart != curr.showDiffsWithCounterpart ||
          prev.showTajweedColors != curr.showTajweedColors ||
          prev.memorizationMode != curr.memorizationMode ||
          prev.revealedMemorizationKeys != curr.revealedMemorizationKeys,
      builder: (context, qiraatState) {
        final paper = qiraatState.paperTheme;
        final isDark = paper.effectiveIsDark(systemIsDark: systemIsDark);
        final pageBg = paper.backgroundColor(isDark: systemIsDark);
        final borderGold = paper.borderGoldColor(isDark: systemIsDark);
        final layout = qiraatState.loadedPages[widget.page] ??
            context.read<MushafQiraatCubit>().getCachedPageSync(widget.page);
        if (layout == null) {
          return ColoredBox(
            color: pageBg,
            child: const Center(child: CircularProgressIndicator(strokeWidth: 2.2)),
          );
        }

        return BlocBuilder<QuranCubit, QuranState>(
          buildWhen: (prev, curr) {
            final prevOnThisPage = prev.selectedAyah.page == widget.page;
            final currOnThisPage = curr.selectedAyah.page == widget.page;
            final selectionChangedForThisPage =
                (prevOnThisPage || currOnThisPage) && prev.selectedAyah != curr.selectedAyah;
            return selectionChangedForThisPage || prev.markedAyahs != curr.markedAyahs;
          },
          builder: (context, quranState) {
            final isOpeningPage = widget.page == 1 || widget.page == 2;
            final markedKeys = quranState.markedAyahs.isEmpty
                ? const <String>{}
                : quranState.markedAyahs.map((a) => '${a.surahNumber}:${a.number}').toSet();

            return Semantics(
              label: AppStrings.of(context).a11yMushafPageLabel(
                context.isArabicLang
                    ? layout.pageNumber.arabicNumber
                    : '${layout.pageNumber}',
              ),
              child: ColoredBox(
                color: pageBg,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isOpeningPage ? 10 : 7,
                    vertical: isOpeningPage ? 6 : 2,
                  ),
                  child: Column(
                    children: [
                      _buildTopMetaBar(context, layout, qiraatState),
                      Expanded(
                        child: Container(
                          width: double.infinity,
                          margin: isOpeningPage
                              ? const EdgeInsets.symmetric(vertical: 4)
                              : EdgeInsets.zero,
                          padding: EdgeInsets.symmetric(
                            horizontal: isOpeningPage ? 14 : 0,
                            vertical: isOpeningPage ? 16 : 2,
                          ),
                          decoration: isOpeningPage
                              ? BoxDecoration(
                                  border: Border.all(
                                    color: borderGold.withValues(alpha: 0.9),
                                    width: 2.0,
                                  ),
                                  borderRadius: BorderRadius.circular(14),
                                )
                              : null,
                          child: LayoutBuilder(
                            builder: (context, frameConstraints) {
                              final isPhoneLandscape =
                                  frameConstraints.maxWidth > frameConstraints.maxHeight &&
                                      frameConstraints.maxHeight < 460;
                              if (qiraatState.largeTextMode || isPhoneLandscape) {
                                return _buildScrollableLargeView(
                                  context: context,
                                  layout: layout,
                                  qiraatState: qiraatState,
                                  quranState: quranState,
                                  markedKeys: markedKeys,
                                  effectiveIsDark: isDark,
                                );
                              }
                              return _buildLinesColumn(
                                context: context,
                                layout: layout,
                                qiraatState: qiraatState,
                                quranState: quranState,
                                markedKeys: markedKeys,
                                isOpeningPage: isOpeningPage,
                                effectiveIsDark: isDark,
                                lineMaxWidth: frameConstraints.maxWidth,
                                frameMaxHeight: frameConstraints.maxHeight,
                              );
                            },
                          ),
                        ),
                      ),
                      _buildBottomPageNumber(context, layout, qiraatState),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildTopMetaBar(
    BuildContext context,
    MushafPageLayout layout,
    MushafQiraatState qiraatState,
  ) {
    final s = AppStrings.of(context);
    final paper = qiraatState.paperTheme;
    final isDark = paper.effectiveIsDark(systemIsDark: context.isDark);
    final mutedText = paper.mutedTextColor(isDark: context.isDark);
    final primary = context.themeColors.primary;
    final diffAccent = AppThemes.diffAccent(isDark ? Brightness.dark : Brightness.light);
    final juzStr = context.isArabicLang ? layout.juz.arabicNumber : '${layout.juz}';
    final diffCount =
        layout.diffCountForPair(qiraatState.activeRiwayah, qiraatState.compareRiwayah);
    final diffStr = context.isArabicLang ? diffCount.arabicNumber : '$diffCount';

    if (qiraatState.isMemorizationActive) {
      final hasRevealed = qiraatState.revealedMemorizationKeys.isNotEmpty;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
        child: Row(
          children: [
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                context
                    .read<MushafQiraatCubit>()
                    .setMemorizationMode(MemorizationMaskMode.off);
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: primary.withValues(alpha: isDark ? 0.24 : 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: primary.withValues(alpha: 0.45)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.close_rounded, size: 13, color: primary),
                    const SizedBox(width: 4),
                    Text(
                      s.quranHifzExitShort,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                HapticFeedback.selectionClick();
                final cubit = context.read<MushafQiraatCubit>();
                if (hasRevealed) {
                  cubit.hideAllMemorization();
                } else {
                  cubit.revealAllOnPage(widget.page);
                }
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.08)
                      : Colors.black.withValues(alpha: 0.06),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      hasRevealed
                          ? Icons.visibility_off_rounded
                          : Icons.visibility_rounded,
                      size: 13,
                      color: mutedText,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      hasRevealed ? s.quranHifzHideAll : s.quranHifzRevealPage,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: mutedText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                s.quranSurahPrefix(layout.primarySurahNameAr),
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: mutedText),
              ),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
      child: Row(
        children: [
          Text(
            s.quranJuzNumber(juzStr),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: mutedText),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: () => MushafRiwayahPickerSheet.show(context),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                qiraatState.activeProfile.localizedShortLabel(s),
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: primary),
              ),
            ),
          ),
          if (qiraatState.showDiffsWithCounterpart && diffCount > 0) ...[
            const SizedBox(width: 6),
            GestureDetector(
              onTap: () => MushafPageDiffsSheet.show(context, widget.page),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: diffAccent.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: diffAccent.withValues(alpha: 0.35)),
                ),
                child: Text(
                  s.quranDiffCountShort(diffStr),
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: diffAccent),
                ),
              ),
            ),
          ],
          const Spacer(),
          Text(
            s.quranSurahPrefix(layout.primarySurahNameAr),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: mutedText),
          ),
        ],
      ),
    );
  }

  Widget _buildLinesColumn({
    required BuildContext context,
    required MushafPageLayout layout,
    required MushafQiraatState qiraatState,
    required QuranState quranState,
    required Set<String> markedKeys,
    required bool isOpeningPage,
    required bool effectiveIsDark,
    required double lineMaxWidth,
    required double frameMaxHeight,
  }) {
    final isDark = effectiveIsDark;
    final activeFont = qiraatState.activeProfile.fontFamily;
    final primary = context.themeColors.primary;
    final diffColor = AppThemes.diffAccent(isDark ? Brightness.dark : Brightness.light);
    final metrics = Mushaf15LinePage.computeUniformPageMetrics(
      layout: layout,
      activeRiwayah: qiraatState.activeRiwayah,
      compareRiwayah: qiraatState.compareRiwayah,
      activeFont: activeFont,
      showDiffs: qiraatState.showDiffsWithCounterpart,
      lineMaxWidth: lineMaxWidth,
      frameMaxHeight: frameMaxHeight,
      isOpeningPage: isOpeningPage,
    );
    final inkColor = qiraatState.paperTheme.inkColor(isDark: context.isDark);
    final ayahEndColor = AppThemes.ayahEndAccent(isDark ? Brightness.dark : Brightness.light, primary);
    final inkShadow = Shadow(
      offset: const Offset(0.32, 0.16),
      blurRadius: 0.0,
      color: inkColor.withValues(alpha: isDark ? 0.28 : 0.55),
    );
    final ayahEndShadow = Shadow(
      offset: const Offset(0.28, 0.14),
      blurRadius: 0.0,
      color: ayahEndColor.withValues(alpha: isDark ? 0.24 : 0.38),
    );
    final diffShadow = Shadow(
      offset: const Offset(0.28, 0.14),
      blurRadius: 0.0,
      color: diffColor.withValues(alpha: isDark ? 0.24 : 0.38),
    );
    final baseStyle = TextStyle(
      fontFamily: activeFont,
      fontSize: metrics.fontSize,
      height: 1.25,
      color: inkColor,
      shadows: [inkShadow],
    );
    final ayahEndStyle = baseStyle.copyWith(
      color: ayahEndColor,
      shadows: [ayahEndShadow],
    );
    final diffStyle = baseStyle.copyWith(
      color: diffColor,
      shadows: [diffShadow],
    );
    final selectedBg = primary.withValues(alpha: isDark ? 0.30 : 0.20);
    final diffBg = diffColor.withValues(alpha: isDark ? 0.22 : 0.11);
    final markedBg = Colors.amber.withValues(alpha: isDark ? 0.20 : 0.18);
    final diffBorder = Border(
      bottom: BorderSide(color: diffColor.withValues(alpha: 0.75), width: 1.4),
    );

    return Column(
      mainAxisAlignment: isOpeningPage ? MainAxisAlignment.center : MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: List.generate(layout.lines.length, (idx) {
        final line = layout.lines[idx];
        final isLastLineBeforeNextSurah = (idx + 1 < layout.lines.length &&
                layout.lines[idx + 1].lineType == MushafLineType.surahHeader) ||
            (widget.page == 604 && idx == layout.lines.length - 1);
        final lineWidget = _buildSingleLine(
          context: context,
          line: line,
          layout: layout,
          qiraatState: qiraatState,
          quranState: quranState,
          markedKeys: markedKeys,
          activeFont: activeFont,
          lineMaxWidth: lineMaxWidth,
          uniformFontSize: metrics.fontSize,
          uniformScaleY: metrics.scaleY,
          baseStyle: baseStyle,
          ayahEndStyle: ayahEndStyle,
          diffStyle: diffStyle,
          selectedBg: selectedBg,
          diffBg: diffBg,
          markedBg: markedBg,
          diffBorder: diffBorder,
          isSurahClosingLine: isLastLineBeforeNextSurah,
        );

        return isOpeningPage
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: lineWidget,
              )
            : Expanded(child: lineWidget);
      }),
    );
  }

  Widget _buildSingleLine({
    required BuildContext context,
    required MushafLine line,
    required MushafPageLayout layout,
    required MushafQiraatState qiraatState,
    required QuranState quranState,
    required Set<String> markedKeys,
    required String activeFont,
    required double lineMaxWidth,
    required double uniformFontSize,
    required double uniformScaleY,
    required TextStyle baseStyle,
    required TextStyle ayahEndStyle,
    required TextStyle diffStyle,
    required Color selectedBg,
    required Color diffBg,
    required Color markedBg,
    required Border diffBorder,
    required bool isSurahClosingLine,
  }) {
    if (line.lineType == MushafLineType.surahHeader) {
      return MushafSurahHeaderBanner(surahNameAr: line.surahNameAr);
    }
    if (line.lineType == MushafLineType.basmalah) {
      return MushafBasmalahLine(
        fontFamily: activeFont,
        fontSize: math.max(uniformFontSize, 22.0),
      );
    }

    final selectedAyah = quranState.selectedAyah;
    final hasSelectionOnPage = selectedAyah.page == widget.page;
    final hasMarked = markedKeys.isNotEmpty;
    final isShortLine = line.isCentered || (isSurahClosingLine && line.words.length <= 4);
    final ayahBoundsMap = qiraatState.isMemorizationActive
        ? layout.ayahWordIndexBounds
        : const <String, ({int minIdx, int maxIdx})>{};

    final isDark = qiraatState.paperTheme.effectiveIsDark(systemIsDark: context.isDark);
    final wordWidgets = <Widget>[];
    final wordIndexMap = <MushafWord?>[];
    final highlightRuns = <_WordHighlightSpec?>[];
    bool hasContinuousHighlight = false;

    for (int i = 0; i < line.words.length; i++) {
      final word = line.words[i];
      final isSelectedAyah = hasSelectionOnPage &&
          selectedAyah.surahNumber == word.surahNumber &&
          selectedAyah.number == word.ayahNumber;
      final displayText = word.textFor(qiraatState.activeRiwayah);
      if (displayText.isEmpty) continue;
      final isMarkedAyah =
          hasMarked && markedKeys.contains('${word.surahNumber}:${word.ayahNumber}');
      final bounds = ayahBoundsMap['${word.surahNumber}:${word.ayahNumber}'];
      final isMasked = qiraatState.isWordMasked(word, ayahBounds: bounds);
      final showDiffHighlight = !isMasked &&
          qiraatState.showDiffsWithCounterpart &&
          word.hasDiffBetween(qiraatState.activeRiwayah, qiraatState.compareRiwayah);

      String? nextNonEndText;
      if (qiraatState.showTajweedColors && !word.isAyahEnd) {
        for (int k = i + 1; k < line.words.length; k++) {
          final cand = line.words[k];
          if (cand.isAyahEnd) break;
          final t = cand.textFor(qiraatState.activeRiwayah);
          if (t.isNotEmpty) {
            nextNonEndText = t;
            break;
          }
        }
      }

      final TextStyle style = word.isAyahEnd
          ? ayahEndStyle
          : (showDiffHighlight ? diffStyle : baseStyle);

      final useTajweed = qiraatState.showTajweedColors &&
          !isMasked &&
          !word.isAyahEnd &&
          !showDiffHighlight;

      Widget wordWidget = useTajweed
          ? Text.rich(
              TajweedColorizer.buildWordSpan(
                wordText: displayText,
                nextWordText: nextNonEndText,
                baseStyle: style,
                isDark: isDark,
              ),
              textDirection: TextDirection.rtl,
              textScaler: TextScaler.noScaling,
            )
          : Text(
              displayText,
              textDirection: TextDirection.rtl,
              textScaler: TextScaler.noScaling,
              style: style,
            );

      if (isMasked) {
        final maskFill = context.themeColors.primary.withValues(
          alpha: isDark ? 0.24 : 0.13,
        );
        wordWidget = DecoratedBox(
          decoration: BoxDecoration(
            color: maskFill,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: context.themeColors.primary.withValues(alpha: isDark ? 0.42 : 0.25),
              width: 0.7,
            ),
          ),
          child: Opacity(
            opacity: 0.0,
            child: wordWidget,
          ),
        );
      } else if (showDiffHighlight) {
        wordWidget = DecoratedBox(
          decoration: BoxDecoration(
            color: diffBg,
            borderRadius: BorderRadius.circular(4),
            border: diffBorder,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: wordWidget,
          ),
        );
      }

      // Only attach a dedicated per-word tap target on highlighted diff words (0-2 per page)
      if (showDiffHighlight) {
        wordWidget = GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _openAyahSheet(
            context: context,
            word: word,
            layout: layout,
            activeRiwayah: qiraatState.activeRiwayah,
          ),
          child: wordWidget,
        );
      }

      wordWidgets.add(wordWidget);
      wordIndexMap.add(word);
      if (isSelectedAyah || isMarkedAyah) {
        hasContinuousHighlight = true;
        highlightRuns.add(
          _WordHighlightSpec(
            ayahKey: '${word.surahNumber}:${word.ayahNumber}',
            color: isSelectedAyah ? selectedBg : markedBg,
          ),
        );
      } else {
        highlightRuns.add(null);
      }

      if (isShortLine && i < line.words.length - 1) {
        wordWidgets.add(const SizedBox(width: 5));
        wordIndexMap.add(null);
        final nextWord = line.words[i + 1];
        final sameAyahAsNext =
            nextWord.surahNumber == word.surahNumber && nextWord.ayahNumber == word.ayahNumber;
        if (sameAyahAsNext && (isSelectedAyah || isMarkedAyah)) {
          highlightRuns.add(
            _WordHighlightSpec(
              ayahKey: '${word.surahNumber}:${word.ayahNumber}',
              color: isSelectedAyah ? selectedBg : markedBg,
            ),
          );
        } else {
          highlightRuns.add(null);
        }
      }
    }

    final rowKey = GlobalKey();
    Widget lineRow = Row(
      key: rowKey,
      textDirection: TextDirection.rtl,
      mainAxisAlignment:
          isShortLine ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
      mainAxisSize: MainAxisSize.max,
      children: wordWidgets,
    );

    if (hasContinuousHighlight) {
      lineRow = _ContinuousAyahHighlightBox(
        specs: highlightRuns,
        child: lineRow,
      );
    }

    Widget lineContent = SizedBox(
      width: lineMaxWidth,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.center,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: lineMaxWidth),
          child: lineRow,
        ),
      ),
    );
    if (uniformScaleY > 1.005) {
      lineContent = Transform.scale(
        scaleX: 1.0,
        scaleY: uniformScaleY,
        alignment: Alignment.center,
        child: lineContent,
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) {
        final tappedWord = _hitTestWordExact(
              rowKey: rowKey,
              wordIndexMap: wordIndexMap,
              globalPosition: details.globalPosition,
            ) ??
            _hitTestWordInLine(
              line: line,
              localDx: details.localPosition.dx,
              lineWidth: lineMaxWidth,
              activeRiwayah: qiraatState.activeRiwayah,
              isShortLine: isShortLine,
            );
        if (tappedWord == null) {
          context.read<QuranCubit>().pagePressed();
          return;
        }
        final isDiff = qiraatState.showDiffsWithCounterpart &&
            tappedWord.hasDiffBetween(qiraatState.activeRiwayah, qiraatState.compareRiwayah);
        _handleWordTap(
          context: context,
          word: tappedWord,
          layout: layout,
          qiraatState: qiraatState,
          isDiffHighlight: isDiff,
        );
      },
      onLongPressStart: (details) {
        final tappedWord = _hitTestWordExact(
              rowKey: rowKey,
              wordIndexMap: wordIndexMap,
              globalPosition: details.globalPosition,
            ) ??
            _hitTestWordInLine(
              line: line,
              localDx: details.localPosition.dx,
              lineWidth: lineMaxWidth,
              activeRiwayah: qiraatState.activeRiwayah,
              isShortLine: isShortLine,
            );
        if (tappedWord != null) {
          _openAyahSheet(
            context: context,
            word: tappedWord,
            layout: layout,
            activeRiwayah: qiraatState.activeRiwayah,
          );
        }
      },
      child: lineContent,
    );
  }

  /// Scrollable large-font view used automatically in phone landscape mode
  /// and when the user enables Large Readable Mode for comfort.
  Widget _buildScrollableLargeView({
    required BuildContext context,
    required MushafPageLayout layout,
    required MushafQiraatState qiraatState,
    required QuranState quranState,
    required Set<String> markedKeys,
    required bool effectiveIsDark,
  }) {
    final activeFont = qiraatState.activeProfile.fontFamily;
    final inkColor = qiraatState.paperTheme.inkColor(isDark: context.isDark);
    final primary = context.themeColors.primary;
    final ayahEndColor = AppThemes.ayahEndAccent(
      effectiveIsDark ? Brightness.dark : Brightness.light,
      primary,
    );
    final diffColor = AppThemes.diffAccent(
      effectiveIsDark ? Brightness.dark : Brightness.light,
    );

    final baseStyle = TextStyle(
      fontFamily: activeFont,
      fontSize: 27,
      height: 1.9,
      color: inkColor,
    );

    final blocks = <Widget>[];
    final currentAyahWords = <MushafWord>[];

    final ayahBoundsMap = qiraatState.isMemorizationActive
        ? layout.ayahWordIndexBounds
        : const <String, ({int minIdx, int maxIdx})>{};

    void flushAyah() {
      if (currentAyahWords.isEmpty) return;
      final firstWord = currentAyahWords.first;
      final isSelected = quranState.selectedAyah.page == widget.page &&
          quranState.selectedAyah.surahNumber == firstWord.surahNumber &&
          quranState.selectedAyah.number == firstWord.ayahNumber;
      final bounds = ayahBoundsMap['${firstWord.surahNumber}:${firstWord.ayahNumber}'];
      final spans = <InlineSpan>[];
      for (int wi = 0; wi < currentAyahWords.length; wi++) {
        final w = currentAyahWords[wi];
        final txt = w.textFor(qiraatState.activeRiwayah);
        if (txt.isEmpty) continue;
        final masked = qiraatState.isWordMasked(w, ayahBounds: bounds);
        final isDiff = !masked &&
            qiraatState.showDiffsWithCounterpart &&
            w.hasDiffBetween(qiraatState.activeRiwayah, qiraatState.compareRiwayah);
        if (qiraatState.showTajweedColors && !masked && !w.isAyahEnd && !isDiff) {
          String? nextTxt;
          if (wi + 1 < currentAyahWords.length && !currentAyahWords[wi + 1].isAyahEnd) {
            nextTxt = currentAyahWords[wi + 1].textFor(qiraatState.activeRiwayah);
          }
          spans.add(
            TajweedColorizer.buildWordSpan(
              wordText: txt,
              nextWordText: nextTxt,
              baseStyle: baseStyle,
              isDark: effectiveIsDark,
              trailingText: ' ',
            ),
          );
          continue;
        }
        spans.add(
          TextSpan(
            text: '$txt ',
            style: baseStyle.copyWith(
              color: masked
                  ? Colors.transparent
                  : (w.isAyahEnd
                      ? ayahEndColor
                      : (isDiff ? diffColor : inkColor)),
              backgroundColor: masked
                  ? primary.withValues(alpha: effectiveIsDark ? 0.25 : 0.14)
                  : (isDiff
                      ? diffColor.withValues(alpha: effectiveIsDark ? 0.2 : 0.1)
                      : null),
            ),
          ),
        );
      }
      blocks.add(
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            if (qiraatState.isMemorizationActive) {
              HapticFeedback.selectionClick();
              context.read<MushafQiraatCubit>().toggleRevealMemorizationWord(firstWord);
            } else {
              _openAyahSheet(
                context: context,
                word: firstWord,
                layout: layout,
                activeRiwayah: qiraatState.activeRiwayah,
              );
            }
          },
          child: Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? primary.withValues(alpha: effectiveIsDark ? 0.24 : 0.12)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(10),
            ),
            child: RichText(
              textDirection: TextDirection.rtl,
              textAlign: TextAlign.justify,
              text: TextSpan(children: spans),
            ),
          ),
        ),
      );
      currentAyahWords.clear();
    }

    for (final line in layout.lines) {
      if (line.lineType == MushafLineType.surahHeader) {
        flushAyah();
        blocks.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: MushafSurahHeaderBanner(surahNameAr: line.surahNameAr),
          ),
        );
      } else if (line.lineType == MushafLineType.basmalah) {
        flushAyah();
        blocks.add(
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: MushafBasmalahLine(fontFamily: activeFont, fontSize: 25),
          ),
        );
      } else {
        for (final w in line.words) {
          currentAyahWords.add(w);
          if (w.isAyahEnd) flushAyah();
        }
      }
    }
    flushAyah();

    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: blocks,
      ),
    );
  }

  /// Pixel-exact hit-testing against the laid-out `RenderFlex` child rects so
  /// tapping any word (including centered short lines like Al-Fatihah) selects
  /// the exact word under the user's finger.
  MushafWord? _hitTestWordExact({
    required GlobalKey rowKey,
    required List<MushafWord?> wordIndexMap,
    required Offset globalPosition,
  }) {
    final renderObj = rowKey.currentContext?.findRenderObject();
    if (renderObj is! RenderFlex || !renderObj.hasSize) return null;

    final localPt = renderObj.globalToLocal(globalPosition);
    RenderBox? child = renderObj.firstChild;
    int idx = 0;
    MushafWord? nearest;
    double nearestDist = double.infinity;

    while (child != null && idx < wordIndexMap.length) {
      final pd = child.parentData as FlexParentData;
      final word = wordIndexMap[idx];
      if (word != null) {
        final rect = Rect.fromLTWH(
          pd.offset.dx,
          pd.offset.dy,
          child.size.width,
          child.size.height,
        );
        if (rect.inflate(3).contains(localPt)) {
          return word;
        }
        final centerX = rect.center.dx;
        final dx = (localPt.dx - centerX).abs();
        if (dx < nearestDist && dx <= 28) {
          nearestDist = dx;
          nearest = word;
        }
      }
      child = pd.nextSibling;
      idx++;
    }
    return nearest;
  }

  /// Fallback proportional word hit-testing if RenderFlex isn't mounted yet.
  MushafWord? _hitTestWordInLine({
    required MushafLine line,
    required double localDx,
    required double lineWidth,
    required QiraahRiwayah activeRiwayah,
    bool isShortLine = false,
  }) {
    if (line.words.isEmpty || lineWidth <= 0) return null;
    if (isShortLine && (localDx < lineWidth * 0.1 || localDx > lineWidth * 0.9)) {
      return null;
    }
    if (line.words.length == 1) return line.words.first;

    final rtlRatio = ((lineWidth - localDx) / lineWidth).clamp(0.0, 1.0);
    double totalWeight = 0;
    final weights = <double>[];
    for (final w in line.words) {
      final cleanLen = w
          .textFor(activeRiwayah)
          .replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]'), '')
          .length;
      final weight = cleanLen.toDouble() + 1.5;
      weights.add(weight);
      totalWeight += weight;
    }

    double cumulative = 0;
    for (int i = 0; i < line.words.length; i++) {
      cumulative += weights[i] / totalWeight;
      if (rtlRatio <= cumulative) return line.words[i];
    }
    return line.words.last;
  }

  void _handleWordTap({
    required BuildContext context,
    required MushafWord word,
    required MushafPageLayout layout,
    required MushafQiraatState qiraatState,
    required bool isDiffHighlight,
  }) {
    if (qiraatState.isMemorizationActive) {
      HapticFeedback.selectionClick();
      context.read<MushafQiraatCubit>().toggleRevealMemorizationWord(word);
      return;
    }

    if (isDiffHighlight) {
      _openAyahSheet(
        context: context,
        word: word,
        layout: layout,
        activeRiwayah: qiraatState.activeRiwayah,
      );
      return;
    }

    final quranCubit = context.read<QuranCubit>();
    final currentlySelected = quranCubit.state.selectedAyah;
    if (currentlySelected.surahNumber == word.surahNumber &&
        currentlySelected.number == word.ayahNumber) {
      _openAyahSheet(
        context: context,
        word: word,
        layout: layout,
        activeRiwayah: qiraatState.activeRiwayah,
      );
    } else {
      quranCubit.pagePressed();
    }
  }

  void _openAyahSheet({
    required BuildContext context,
    required MushafWord word,
    required MushafPageLayout layout,
    required QiraahRiwayah activeRiwayah,
  }) {
    final quranCubit = context.read<QuranCubit>();
    final ayah = quranCubit.getAyah(word.surahNumber, word.ayahNumber);
    if (ayah.number == 0) return;

    quranCubit.updateSelectedAyah(ayah);

    final compareRiwayah = context.read<MushafQiraatCubit>().state.compareRiwayah;
    final ayahDiffWords = layout.lines
        .expand((l) => l.words)
        .where(
          (w) =>
              w.surahNumber == word.surahNumber &&
              w.ayahNumber == word.ayahNumber &&
              w.hasDiffBetween(activeRiwayah, compareRiwayah),
        )
        .toList();

    MushafAyahActionSheet.show(
      context: context,
      ayah: ayah,
      activeRiwayah: activeRiwayah,
      compareRiwayah: compareRiwayah,
      ayahDiffWords: ayahDiffWords,
      tappedWord: word,
    );
  }

  Widget _buildBottomPageNumber(
    BuildContext context,
    MushafPageLayout layout,
    MushafQiraatState qiraatState,
  ) {
    final mutedText = qiraatState.paperTheme.mutedTextColor(isDark: context.isDark);
    final pageText = context.isArabicLang
        ? layout.pageNumber.arabicNumber
        : '${layout.pageNumber}';
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.read<QuranCubit>().toggleTopFooterPart(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 2),
        child: Text(
          pageText,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: mutedText,
          ),
        ),
      ),
    );
  }
}

class _WordHighlightSpec {
  final String ayahKey;
  final Color color;

  const _WordHighlightSpec({required this.ayahKey, required this.color});

  @override
  bool operator ==(Object other) =>
      other is _WordHighlightSpec && ayahKey == other.ayahKey && color == other.color;

  @override
  int get hashCode => Object.hash(ayahKey, color);
}

/// Paints a seamless, continuous highlight background spanning all words AND
/// inter-word spaces belonging to the same selected or marked ayah on a
/// justified Mushaf line, without altering 15-line word justification.
class _ContinuousAyahHighlightBox extends SingleChildRenderObjectWidget {
  final List<_WordHighlightSpec?> specs;

  const _ContinuousAyahHighlightBox({
    required this.specs,
    required super.child,
  });

  @override
  _RenderContinuousAyahHighlightBox createRenderObject(BuildContext context) {
    return _RenderContinuousAyahHighlightBox(specs: specs);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderContinuousAyahHighlightBox renderObject,
  ) {
    renderObject.specs = specs;
  }
}

class _RenderContinuousAyahHighlightBox extends RenderProxyBox {
  List<_WordHighlightSpec?> _specs;

  _RenderContinuousAyahHighlightBox({required List<_WordHighlightSpec?> specs})
      : _specs = specs;

  set specs(List<_WordHighlightSpec?> value) {
    if (_listEquals(_specs, value)) return;
    _specs = value;
    markNeedsPaint();
  }

  static bool _listEquals(List<_WordHighlightSpec?> a, List<_WordHighlightSpec?> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final flex = child;
    if (flex is RenderFlex && _specs.isNotEmpty) {
      final childRects = <Rect>[];
      RenderBox? cursor = flex.firstChild;
      while (cursor != null) {
        final pd = cursor.parentData as FlexParentData;
        childRects.add(
          Rect.fromLTWH(
            offset.dx + pd.offset.dx,
            offset.dy + pd.offset.dy,
            cursor.size.width,
            cursor.size.height,
          ),
        );
        cursor = pd.nextSibling;
      }

      final count = math.min(childRects.length, _specs.length);
      final paint = Paint()..style = PaintingStyle.fill;

      int i = 0;
      while (i < count) {
        final spec = _specs[i];
        if (spec == null) {
          i++;
          continue;
        }

        double minLeft = childRects[i].left;
        double maxRight = childRects[i].right;
        double minTop = childRects[i].top;
        double maxBottom = childRects[i].bottom;

        int j = i + 1;
        while (j < count && _specs[j] == spec) {
          final r = childRects[j];
          if (r.left < minLeft) minLeft = r.left;
          if (r.right > maxRight) maxRight = r.right;
          if (r.top < minTop) minTop = r.top;
          if (r.bottom > maxBottom) maxBottom = r.bottom;
          j++;
        }

        paint.color = spec.color;
        final runRect = RRect.fromLTRBR(
          minLeft - 3,
          minTop,
          maxRight + 3,
          maxBottom,
          const Radius.circular(6),
        );
        context.canvas.drawRRect(runRect, paint);
        i = j;
      }
    }

    super.paint(context, offset);
  }
}
