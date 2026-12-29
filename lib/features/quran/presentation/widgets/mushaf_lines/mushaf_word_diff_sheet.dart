import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/widget/buttons/buttons.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_models.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_sheet.dart';
import 'package:zad_almumin/features/tafseer/tafseer.dart';

import '../../../quran.dart';

class MushafAyahActionSheet extends StatelessWidget {
  final Ayah ayah;
  final MushafWord? tappedWord;
  final QiraahRiwayah activeRiwayah;
  final QiraahRiwayah? compareRiwayah;
  final List<MushafWord> ayahDiffWords;

  const MushafAyahActionSheet({
    super.key,
    required this.ayah,
    required this.activeRiwayah,
    this.compareRiwayah,
    required this.ayahDiffWords,
    this.tappedWord,
  });

  static Future<void> show({
    required BuildContext context,
    required Ayah ayah,
    required QiraahRiwayah activeRiwayah,
    QiraahRiwayah? compareRiwayah,
    required List<MushafWord> ayahDiffWords,
    MushafWord? tappedWord,
  }) {
    final quranCubit = context.read<QuranCubit>();
    final mushafQiraatCubit = context.read<MushafQiraatCubit>();
    final audioBtnCubit = context.read<QuranAudioButtonCubit>();
    final readerCubit = context.read<QuranReaderCubit>();
    final tafseerCubit = context.read<TafseerCubit>();

    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: quranCubit),
          BlocProvider.value(value: mushafQiraatCubit),
          BlocProvider.value(value: audioBtnCubit),
          BlocProvider.value(value: readerCubit),
          BlocProvider.value(value: tafseerCubit),
        ],
        child: MushafAyahActionSheet(
          ayah: ayah,
          activeRiwayah: activeRiwayah,
          compareRiwayah: compareRiwayah ?? mushafQiraatCubit.state.compareRiwayah,
          ayahDiffWords: ayahDiffWords,
          tappedWord: tappedWord,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final sheetBg = isDark ? const Color(0xFF1F2428) : const Color(0xFFFFFCF5);
    final primary = context.themeColors.primary;
    final resolvedCompare =
        compareRiwayah ?? RiwayahCatalog.byType(activeRiwayah).counterpart;
    final focusedDiffWord = (tappedWord != null &&
            tappedWord!.hasDiffBetween(activeRiwayah, resolvedCompare))
        ? tappedWord
        : (ayahDiffWords.isNotEmpty ? ayahDiffWords.first : null);
    final tafseerText = _resolveTafseerText(context);
    final ayahNumStr = context.isArabicLang ? ayah.number.arabicNumber : '${ayah.number}';

    return Container(
      constraints: BoxConstraints(maxHeight: context.height * 0.78),
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    s.quranSurahAyahLabel(ayah.surahName, ayahNumStr),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: primary,
                      fontSize: 14,
                    ),
                  ),
                ),
                const Spacer(),
                _quickActionsRow(context),
              ],
            ),
          ),
          const Divider(height: 1),
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (focusedDiffWord != null) ...[
                    _buildWordDiffComparisonCard(context, focusedDiffWord),
                    const SizedBox(height: 12),
                  ],
                  if (ayahDiffWords.length > 1) ...[
                    _buildOtherDiffWordsChips(context, ayahDiffWords),
                    const SizedBox(height: 12),
                  ],
                  _buildAyahTextCard(context),
                  const SizedBox(height: 12),
                  if (tafseerText.isNotEmpty)
                    _buildTafseerCard(context, tafseerText, title: s.quranSelectedTafseerTitle)
                  else
                    FutureBuilder<String?>(
                      future: context
                          .read<MushafQiraatCubit>()
                          .getOfflineMuyassarTafseer(ayah.surahNumber, ayah.number),
                      builder: (context, snapshot) {
                        final muyassar = snapshot.data ?? '';
                        if (muyassar.isEmpty) return const SizedBox.shrink();
                        return _buildTafseerCard(
                          context,
                          muyassar,
                          title: s.quranDefaultOfflineTafseerTitle,
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _quickActionsRow(BuildContext context) {
    final isMarked = context.watch<QuranCubit>().state.markedAyahs.contains(ayah);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AddBookMarkButton(
          isMarked: isMarked,
          ayah: ayah,
          onDone: () {},
        ),
        AudioPlayPauseButton.multible(
          startAyah: ayah,
          onDone: () => Navigator.of(context).pop(),
        ),
        CopyButton(
          content: ayah.text,
          onDone: () => Navigator.of(context).pop(),
        ),
        IconButton(
          tooltip: AppStrings.of(context).shareCardSheetTitle,
          icon: Icon(Icons.image_outlined, color: context.themeColors.primary),
          onPressed: () {
            final s = AppStrings.of(context);
            final activeProfile = RiwayahCatalog.byType(activeRiwayah);
            final ayahNumStr =
                context.isArabicLang ? ayah.number.arabicNumber : '${ayah.number}';
            final tafseer = _resolveTafseerText(context);
            final pageLayout =
                context.read<MushafQiraatCubit>().getCachedPageSync(ayah.page);
            final riwayahWords = pageLayout == null
                ? const <String>[]
                : pageLayout.lines
                    .expand((l) => l.words)
                    .where((w) =>
                        !w.isAyahEnd &&
                        w.surahNumber == ayah.surahNumber &&
                        w.ayahNumber == ayah.number)
                    .map((w) => w.textFor(activeRiwayah))
                    .where((t) => t.isNotEmpty)
                    .toList();
            final resolvedAyahText =
                riwayahWords.isNotEmpty ? riwayahWords.join(' ') : ayah.text;

            ShareCardSheet.show(
              context,
              ShareCardPayload(
                type: ShareCardType.ayah,
                mainText: resolvedAyahText,
                sourceLabel: s.quranSurahAyahLabel(ayah.surahName, ayahNumStr),
                badgeLabel: activeProfile.localizedName(s),
                secondaryText: tafseer.isNotEmpty ? tafseer : null,
                fontFamily: activeProfile.fontFamily,
                plainTextFallback: '$resolvedAyahText\n[${ayah.surahName}: ${ayah.number}]',
              ),
            );
          },
        ),
        ShareButton(
          content: '${ayah.text}\n[${ayah.surahName}: ${ayah.number}]',
          onDone: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildWordDiffComparisonCard(BuildContext context, MushafWord diffWord) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final activeProfile = RiwayahCatalog.byType(activeRiwayah);
    final resolvedCompare = compareRiwayah ?? activeProfile.counterpart;
    final counterpartProfile = RiwayahCatalog.byType(resolvedCompare);
    final sameImam = RiwayahCatalog.isSameImamPair(activeRiwayah, resolvedCompare);
    final diffAccent = isDark ? const Color(0xFFE07A7A) : const Color(0xFF9E2A2B);
    final activeWord = diffWord.textFor(activeRiwayah);
    final counterpartWord = diffWord.textFor(counterpartProfile.riwayah);
    final pairNote = diffWord.noteForPair(activeRiwayah, resolvedCompare);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: diffAccent.withValues(alpha: isDark ? 0.12 : 0.05),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: diffAccent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.compare_arrows_rounded, color: diffAccent, size: 20),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  s.quranInCounterpartInsteadOf(
                    counterpartProfile.localizedName(s),
                    counterpartWord,
                    activeWord,
                  ),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: diffAccent,
                  ),
                ),
              ),
              if (diffWord.diffCategory != null)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: diffAccent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    diffWord.diffCategory!.localizedLabel(s),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: diffAccent,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _riwayahWordTile(
                  context: context,
                  title: activeProfile.localizedName(s),
                  badge: s.quranCurrentRiwayahBadge,
                  word: activeWord,
                  fontFamily: activeProfile.fontFamily,
                  highlightColor: context.themeColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _riwayahWordTile(
                  context: context,
                  title: counterpartProfile.localizedName(s),
                  badge: sameImam
                      ? s.quranOtherNarratorFromImam(activeProfile.localizedImam(s))
                      : s.riwayahPairCrossImamBadge,
                  word: counterpartWord,
                  fontFamily: counterpartProfile.fontFamily,
                  highlightColor: diffAccent,
                ),
              ),
            ],
          ),
          if (pairNote != null && pairNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF232926) : const Color(0xFFFFFDF8),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: context.themeColors.primary.withValues(alpha: 0.2),
                ),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.record_voice_over_outlined,
                    size: 18,
                    color: context.themeColors.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      pairNote,
                      style: TextStyle(
                        fontSize: 13.5,
                        height: 1.55,
                        color: context.themeColors.onBackground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _riwayahWordTile({
    required BuildContext context,
    required String title,
    required String badge,
    required String word,
    required String fontFamily,
    required Color highlightColor,
  }) {
    final isDark = context.isDark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF282E33) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: highlightColor.withValues(alpha: 0.4)),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: highlightColor,
            ),
          ),
          Text(
            badge,
            style: TextStyle(
              fontSize: 10,
              color: Colors.grey.shade500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            word,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: 28,
              color: isDark ? Colors.white : const Color(0xFF1A1A1A),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtherDiffWordsChips(BuildContext context, List<MushafWord> diffs) {
    final isDark = context.isDark;
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF6EFE0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            AppStrings.of(context).quranAllDifferentWordsInAyah,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: diffs.map((w) {
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF2B3137) : Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.amber.withValues(alpha: 0.45)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      w.hafsText,
                      style: const TextStyle(
                        fontFamily: RiwayahCatalog.hafsFontFamily,
                        fontSize: 19,
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6),
                      child: Icon(Icons.swap_horiz, size: 16, color: Colors.amber),
                    ),
                    Text(
                      w.shubahText ?? w.hafsText,
                      style: const TextStyle(
                        fontFamily: RiwayahCatalog.shubahFontFamily,
                        fontSize: 19,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAyahTextCard(BuildContext context) {
    final isDark = context.isDark;
    final profile = RiwayahCatalog.byType(activeRiwayah);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF262B30) : const Color(0xFFF7F2E7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        ayah.text.trim(),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: profile.fontFamily,
          fontSize: 22,
          height: 1.75,
          color: isDark ? const Color(0xFFECE8DD) : const Color(0xFF1A1A1A),
        ),
      ),
    );
  }

  Widget _buildTafseerCard(
    BuildContext context,
    String tafseerText, {
    String? title,
  }) {
    final resolvedTitle = title ?? AppStrings.of(context).quranSelectedTafseerTitle;
    final primary = context.themeColors.primary;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: primary.withValues(alpha: 0.25)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book_rounded, size: 18, color: primary),
              const SizedBox(width: 6),
              Text(
                resolvedTitle,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            tafseerText,
            textAlign: TextAlign.justify,
            style: TextStyle(
              fontSize: 15,
              height: 1.65,
              color: context.themeColors.onBackground,
            ),
          ),
        ],
      ),
    );
  }

  String _resolveTafseerText(BuildContext context) {
    final model = context.read<TafseerCubit>().state.tafseerDataModel;
    final surahs = model.surahs.where((s) => s.surahNumber == ayah.surahNumber);
    if (surahs.isEmpty) return '';
    final ayahs = surahs.first.ayahsTafseer.where((a) => a.ayahNumber == ayah.number);
    if (ayahs.isEmpty) return '';
    return ayahs.first.tafseerText;
  }
}
