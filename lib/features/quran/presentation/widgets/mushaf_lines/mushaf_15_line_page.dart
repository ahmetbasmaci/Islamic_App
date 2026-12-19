import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

import '../../../quran.dart';

/// Authentic 15-line Madinah Mushaf page renderer (Ayah-app style).
/// Renders each page with exact printed Mushaf line arrangement while keeping
/// every single ayah & Hafs/Shu'bah differing word interactive and tappable.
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
    context.read<MushafQiraatCubit>().ensurePageLoaded(widget.page);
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
    final pageBg = isDark ? const Color(0xFF171B1E) : const Color(0xFFFCF8EE);
    final borderGold = isDark ? const Color(0xFF3E4A42) : const Color(0xFFD9C79E);

    return BlocBuilder<MushafQiraatCubit, MushafQiraatState>(
      builder: (context, qiraatState) {
        final layout = qiraatState.loadedPages[widget.page];
        if (layout == null) {
          return Container(
            color: pageBg,
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        return BlocBuilder<QuranCubit, QuranState>(
          buildWhen: (prev, curr) =>
              prev.selectedAyah != curr.selectedAyah ||
              prev.markedAyahs != curr.markedAyahs,
          builder: (context, quranState) {
            final isOpeningPage = widget.page == 1 || widget.page == 2;
            return Container(
              color: pageBg,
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
                      child: _buildLinesColumn(
                        context: context,
                        layout: layout,
                        qiraatState: qiraatState,
                        quranState: quranState,
                        isOpeningPage: isOpeningPage,
                      ),
                    ),
                  ),
                  _buildBottomPageNumber(context, layout),
                ],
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
    final diffAccent = isDark ? const Color(0xFFE57373) : const Color(0xFFB71C1C);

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
    required bool isOpeningPage,
  }) {
    final activeFont = qiraatState.activeProfile.fontFamily;
    final lines = layout.lines;

    return Column(
      mainAxisAlignment: isOpeningPage ? MainAxisAlignment.center : MainAxisAlignment.spaceEvenly,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: lines.map((line) {
        final lineWidget = _buildSingleLine(
          context: context,
          line: line,
          layout: layout,
          qiraatState: qiraatState,
          quranState: quranState,
          activeFont: activeFont,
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
    required String activeFont,
  }) {
    if (line.lineType == MushafLineType.surahHeader) {
      return MushafSurahHeaderBanner(surahNameAr: line.surahNameAr);
    }
    if (line.lineType == MushafLineType.basmalah) {
      return MushafBasmalahLine(fontFamily: activeFont);
    }

    final isDark = context.isDark;
    final textColor = isDark ? const Color(0xFFECE8DD) : const Color(0xFF1A1A1A);
    final primary = context.themeColors.primary;
    final diffColor = isDark ? const Color(0xFFFF8A80) : const Color(0xFFB71C1C);

    final selectedAyah = quranState.selectedAyah;
    final markedKeys = quranState.markedAyahs
        .map((a) => '${a.surahNumber}:${a.number}')
        .toSet();

    final isShortLine = line.isCentered || line.words.length <= 4;

    final wordWidgets = line.words.map((word) {
      final isSelectedAyah = selectedAyah.surahNumber == word.surahNumber &&
          selectedAyah.number == word.ayahNumber;
      final isMarkedAyah = markedKeys.contains('${word.surahNumber}:${word.ayahNumber}');
      final showDiffHighlight =
          qiraatState.showDiffsWithCounterpart && word.hasDiffBetweenHafsAndShubah;

      Color? wordBg;
      if (isSelectedAyah) {
        wordBg = primary.withValues(alpha: isDark ? 0.30 : 0.20);
      } else if (showDiffHighlight) {
        wordBg = diffColor.withValues(alpha: isDark ? 0.22 : 0.11);
      } else if (isMarkedAyah) {
        wordBg = Colors.amber.withValues(alpha: isDark ? 0.20 : 0.18);
      }

      final displayText = word.textFor(qiraatState.activeRiwayah);
      final wordTextColor = word.isAyahEnd
          ? (isDark ? const Color(0xFFD9B86C) : primary)
          : (showDiffHighlight ? diffColor : textColor);

      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _handleWordTap(
          context: context,
          word: word,
          layout: layout,
          qiraatState: qiraatState,
          isDiffHighlight: showDiffHighlight,
        ),
        onLongPress: () => _openAyahSheet(
          context: context,
          word: word,
          layout: layout,
          activeRiwayah: qiraatState.activeRiwayah,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 2),
          decoration: BoxDecoration(
            color: wordBg,
            borderRadius: BorderRadius.circular(4),
            border: showDiffHighlight
                ? Border(
                    bottom: BorderSide(
                      color: diffColor.withValues(alpha: 0.75),
                      width: 1.4,
                    ),
                  )
                : null,
          ),
          child: Text(
            displayText,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: activeFont,
              fontSize: 23,
              height: 1.25,
              color: wordTextColor,
            ),
          ),
        ),
      );
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        return SizedBox(
          width: constraints.maxWidth,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.center,
            child: ConstrainedBox(
              constraints: BoxConstraints(minWidth: constraints.maxWidth),
              child: Row(
                textDirection: TextDirection.rtl,
                mainAxisAlignment: isShortLine
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.spaceBetween,
                mainAxisSize: MainAxisSize.max,
                children: isShortLine
                    ? _addHorizontalGaps(wordWidgets, 5)
                    : wordWidgets,
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _addHorizontalGaps(List<Widget> items, double gap) {
    if (items.length <= 1) return items;
    final spaced = <Widget>[];
    for (int i = 0; i < items.length; i++) {
      spaced.add(items[i]);
      if (i < items.length - 1) spaced.add(SizedBox(width: gap));
    }
    return spaced;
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
