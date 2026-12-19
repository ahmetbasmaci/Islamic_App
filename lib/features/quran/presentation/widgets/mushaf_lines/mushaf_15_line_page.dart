import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

import '../../../quran.dart';

/// High-performance 15-line Madinah Mushaf page renderer (Ayah-app style).
/// Optimized for 120 FPS swiping:
/// - Synchronous cache reads + RepaintBoundary per page
/// - Strict BlocBuilder `buildWhen` scoping to this page only
/// - Single LayoutBuilder per page (not per line)
/// - Line-level RTL hit-testing (15 GestureDetectors instead of ~200 per page)
class Mushaf15LinePage extends StatefulWidget {
  final int page;

  const Mushaf15LinePage({super.key, required this.page});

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
    final isDark = context.isDark;
    final pageBg = isDark ? const Color(0xFF111513) : const Color(0xFFFAF6EE);
    final borderGold = isDark ? const Color(0xFF2C3530) : const Color(0xFFD8C7A0);

    return BlocBuilder<MushafQiraatCubit, MushafQiraatState>(
      buildWhen: (prev, curr) =>
          prev.loadedPages[widget.page] != curr.loadedPages[widget.page] ||
          prev.activeRiwayah != curr.activeRiwayah ||
          prev.showDiffsWithCounterpart != curr.showDiffsWithCounterpart,
      builder: (context, qiraatState) {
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

            return ColoredBox(
              color: pageBg,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Column(
                  children: [
                    _buildTopMetaBar(context, layout, qiraatState),
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        margin: const EdgeInsets.symmetric(vertical: 4),
                        padding: EdgeInsets.symmetric(
                          horizontal: isOpeningPage ? 14 : 6,
                          vertical: isOpeningPage ? 16 : 4,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: borderGold.withValues(alpha: isOpeningPage ? 0.9 : 0.45),
                            width: isOpeningPage ? 2.0 : 0.9,
                          ),
                          borderRadius: BorderRadius.circular(isOpeningPage ? 14 : 8),
                        ),
                        child: LayoutBuilder(
                          builder: (context, frameConstraints) {
                            return _buildLinesColumn(
                              context: context,
                              layout: layout,
                              qiraatState: qiraatState,
                              quranState: quranState,
                              markedKeys: markedKeys,
                              isOpeningPage: isOpeningPage,
                              lineMaxWidth: frameConstraints.maxWidth,
                            );
                          },
                        ),
                      ),
                    ),
                    _buildBottomPageNumber(context, layout),
                  ],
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
    final isDark = context.isDark;
    final mutedText = isDark ? const Color(0xFFB8B2A3) : const Color(0xFF5D5340);
    final primary = context.themeColors.primary;
    final diffAccent = isDark ? const Color(0xFFE07A7A) : const Color(0xFF9E2A2B);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      child: Row(
        children: [
          Text(
            'الجزء ${layout.juz.arabicNumber}',
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: mutedText),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              color: primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              qiraatState.activeProfile.shortNameAr,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: primary),
            ),
          ),
          if (qiraatState.showDiffsWithCounterpart && layout.diffWordsCount > 0) ...[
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
                  '${layout.diffWordsCount.arabicNumber} فرق',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: diffAccent),
                ),
              ),
            ),
          ],
          const Spacer(),
          Text(
            'سورة ${layout.primarySurahNameAr}',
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
    required double lineMaxWidth,
  }) {
    final isDark = context.isDark;
    final activeFont = qiraatState.activeProfile.fontFamily;
    final primary = context.themeColors.primary;
    final diffColor = isDark ? const Color(0xFFE07A7A) : const Color(0xFF9E2A2B);
    final baseStyle = TextStyle(
      fontFamily: activeFont,
      fontSize: 23,
      height: 1.25,
      color: isDark ? const Color(0xFFECE8DD) : const Color(0xFF1A1A1A),
    );
    final ayahEndStyle = baseStyle.copyWith(
      color: isDark ? const Color(0xFFD9B86C) : primary,
    );
    final diffStyle = baseStyle.copyWith(color: diffColor);
    final selectedBg = primary.withValues(alpha: isDark ? 0.30 : 0.20);
    final diffBg = diffColor.withValues(alpha: isDark ? 0.22 : 0.11);
    final markedBg = Colors.amber.withValues(alpha: isDark ? 0.20 : 0.18);
    final diffBorder = Border(
      bottom: BorderSide(color: diffColor.withValues(alpha: 0.75), width: 1.4),
    );

    return Column(
      mainAxisAlignment: isOpeningPage ? MainAxisAlignment.center : MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: layout.lines.map((line) {
        final lineWidget = _buildSingleLine(
          context: context,
          line: line,
          layout: layout,
          qiraatState: qiraatState,
          quranState: quranState,
          markedKeys: markedKeys,
          activeFont: activeFont,
          lineMaxWidth: lineMaxWidth,
          baseStyle: baseStyle,
          ayahEndStyle: ayahEndStyle,
          diffStyle: diffStyle,
          selectedBg: selectedBg,
          diffBg: diffBg,
          markedBg: markedBg,
          diffBorder: diffBorder,
        );

        return isOpeningPage
            ? Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: lineWidget,
              )
            : Expanded(child: lineWidget);
      }).toList(),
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
    required TextStyle baseStyle,
    required TextStyle ayahEndStyle,
    required TextStyle diffStyle,
    required Color selectedBg,
    required Color diffBg,
    required Color markedBg,
    required Border diffBorder,
  }) {
    if (line.lineType == MushafLineType.surahHeader) {
      return MushafSurahHeaderBanner(surahNameAr: line.surahNameAr);
    }
    if (line.lineType == MushafLineType.basmalah) {
      return MushafBasmalahLine(fontFamily: activeFont);
    }

    final selectedAyah = quranState.selectedAyah;
    final hasSelectionOnPage = selectedAyah.page == widget.page;
    final hasMarked = markedKeys.isNotEmpty;
    final isShortLine = line.isCentered || line.words.length <= 4;

    final wordWidgets = <Widget>[];
    for (int i = 0; i < line.words.length; i++) {
      final word = line.words[i];
      final isSelectedAyah = hasSelectionOnPage &&
          selectedAyah.surahNumber == word.surahNumber &&
          selectedAyah.number == word.ayahNumber;
      final isMarkedAyah =
          hasMarked && markedKeys.contains('${word.surahNumber}:${word.ayahNumber}');
      final showDiffHighlight =
          qiraatState.showDiffsWithCounterpart && word.hasDiffBetweenHafsAndShubah;

      final displayText = word.textFor(qiraatState.activeRiwayah);
      final TextStyle style = word.isAyahEnd
          ? ayahEndStyle
          : (showDiffHighlight ? diffStyle : baseStyle);

      Widget wordWidget = Text(
        displayText,
        textDirection: TextDirection.rtl,
        style: style,
      );

      if (isSelectedAyah || showDiffHighlight || isMarkedAyah) {
        final bg = isSelectedAyah ? selectedBg : (showDiffHighlight ? diffBg : markedBg);
        wordWidget = DecoratedBox(
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(4),
            border: showDiffHighlight ? diffBorder : null,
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
      if (isShortLine && i < line.words.length - 1) {
        wordWidgets.add(const SizedBox(width: 5));
      }
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapUp: (details) {
        final tappedWord = _hitTestWordInLine(
          line: line,
          localDx: details.localPosition.dx,
          lineWidth: lineMaxWidth,
          activeRiwayah: qiraatState.activeRiwayah,
        );
        if (tappedWord == null) {
          context.read<QuranCubit>().pagePressed();
          return;
        }
        final isDiff =
            qiraatState.showDiffsWithCounterpart && tappedWord.hasDiffBetweenHafsAndShubah;
        _handleWordTap(
          context: context,
          word: tappedWord,
          layout: layout,
          qiraatState: qiraatState,
          isDiffHighlight: isDiff,
        );
      },
      onLongPressStart: (details) {
        final tappedWord = _hitTestWordInLine(
          line: line,
          localDx: details.localPosition.dx,
          lineWidth: lineMaxWidth,
          activeRiwayah: qiraatState.activeRiwayah,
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
      child: SizedBox(
        width: lineMaxWidth,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: ConstrainedBox(
            constraints: BoxConstraints(minWidth: lineMaxWidth),
            child: Row(
              textDirection: TextDirection.rtl,
              mainAxisAlignment:
                  isShortLine ? MainAxisAlignment.center : MainAxisAlignment.spaceBetween,
              mainAxisSize: MainAxisSize.max,
              children: wordWidgets,
            ),
          ),
        ),
      ),
    );
  }

  /// Resolves which MushafWord in an RTL line corresponds to a tap position without
  /// allocating 200+ individual GestureDetectors per page.
  MushafWord? _hitTestWordInLine({
    required MushafLine line,
    required double localDx,
    required double lineWidth,
    required QiraahRiwayah activeRiwayah,
  }) {
    if (line.words.isEmpty || lineWidth <= 0) return null;
    if (line.words.length == 1) return line.words.first;

    final rtlRatio = ((lineWidth - localDx) / lineWidth).clamp(0.0, 1.0);
    double totalWeight = 0;
    final weights = <double>[];
    for (final w in line.words) {
      final weight = w.textFor(activeRiwayah).length.toDouble() + 2.0;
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

    final ayahDiffWords = layout.lines
        .expand((l) => l.words)
        .where(
          (w) =>
              w.surahNumber == word.surahNumber &&
              w.ayahNumber == word.ayahNumber &&
              w.hasDiffBetweenHafsAndShubah,
        )
        .toList();

    MushafAyahActionSheet.show(
      context: context,
      ayah: ayah,
      activeRiwayah: activeRiwayah,
      ayahDiffWords: ayahDiffWords,
      tappedWord: word,
    );
  }

  Widget _buildBottomPageNumber(BuildContext context, MushafPageLayout layout) {
    final isDark = context.isDark;
    final mutedText = isDark ? const Color(0xFFB8B2A3) : const Color(0xFF5D5340);
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Text(
        layout.pageNumber.arabicNumber,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: mutedText,
        ),
      ),
    );
  }
}
