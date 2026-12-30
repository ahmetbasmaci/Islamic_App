import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/core/widget/buttons/buttons.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_models.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_sheet.dart';
import 'package:zad_almumin/features/tadabbur/tadabbur.dart';
import 'package:zad_almumin/features/tafseer/tafseer.dart';

import '../../../quran.dart';
import 'qiraat_diff_highlighter.dart';

class MushafAyahActionSheet extends StatefulWidget {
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
    TadabburCubit? tadabburCubit;
    try {
      tadabburCubit = context.read<TadabburCubit>();
    } catch (_) {}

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
          if (tadabburCubit != null) BlocProvider.value(value: tadabburCubit),
        ],
        child: MushafAyahActionSheet(
          ayah: ayah,
          activeRiwayah: activeRiwayah,
          compareRiwayah:
              compareRiwayah ?? mushafQiraatCubit.state.compareRiwayah,
          ayahDiffWords: ayahDiffWords,
          tappedWord: tappedWord,
        ),
      ),
    );
  }

  @override
  State<MushafAyahActionSheet> createState() => _MushafAyahActionSheetState();
}

class _MushafAyahActionSheetState extends State<MushafAyahActionSheet> {
  MushafWord? _focusedDiffWord;
  QiraahRiwayah? _playingRiwayah;
  late final Future<String?> _offlineTafseerFuture;
  late final Future<List<MutashabihEntry>> _mutashabihatFuture;

  QiraahRiwayah get _resolvedCompare =>
      widget.compareRiwayah ??
      RiwayahCatalog.byType(widget.activeRiwayah).counterpart;

  @override
  void initState() {
    super.initState();
    final tapped = widget.tappedWord;
    _focusedDiffWord = (tapped != null &&
            tapped.hasDiffBetween(widget.activeRiwayah, _resolvedCompare))
        ? tapped
        : (widget.ayahDiffWords.isNotEmpty ? widget.ayahDiffWords.first : null);
    final mushafCubit = context.read<MushafQiraatCubit>();
    _offlineTafseerFuture = mushafCubit.getOfflineMuyassarTafseer(
      widget.ayah.surahNumber,
      widget.ayah.number,
    );
    _mutashabihatFuture = mushafCubit.getMutashabihatForAyah(
      widget.ayah.surahNumber,
      widget.ayah.number,
    );
  }

  String _resolveActiveRiwayahAyahText(BuildContext context) {
    final pageLayout =
        context.read<MushafQiraatCubit>().getCachedPageSync(widget.ayah.page);
    if (pageLayout != null) {
      final riwayahWords = pageLayout.lines
          .expand((l) => l.words)
          .where((w) =>
              !w.isAyahEnd &&
              w.surahNumber == widget.ayah.surahNumber &&
              w.ayahNumber == widget.ayah.number)
          .map((w) => w.textFor(widget.activeRiwayah))
          .where((t) => t.isNotEmpty)
          .toList();
      if (riwayahWords.isNotEmpty) return riwayahWords.join(' ');
    }
    return widget.ayah.text.trim();
  }

  Future<void> _toggleListenRiwayah(
    BuildContext context,
    QiraahRiwayah targetRiwayah,
  ) async {
    final audioCubit = context.read<QuranAudioButtonCubit>();
    final readerCubit = context.read<QuranReaderCubit>();
    final isPlayingThis = _playingRiwayah == targetRiwayah &&
        audioCubit.state is QuranAudioButtonPlayingState;

    HapticFeedback.selectionClick();
    if (isPlayingThis) {
      await audioCubit.stop();
      if (mounted) setState(() => _playingRiwayah = null);
      return;
    }

    final readers = readerCubit.readersForRiwayah(targetRiwayah);
    if (readers.isEmpty) return;

    final currentReader = readerCubit.state.selectedQuranReader;
    final directReader = readers.where((r) =>
        r == QuranReader.warshAbdulBasit ||
        r == QuranReader.ibrahimAldosary ||
        !r.isSurahLevelAudio);
    final reader = currentReader.supportedRiwayah == targetRiwayah
        ? currentReader
        : (directReader.isNotEmpty ? directReader.first : readers.first);

    setState(() => _playingRiwayah = targetRiwayah);
    await audioCubit.playPause(
      ayahs: [widget.ayah],
      startAyahIndex: 0,
      quranReader: reader,
      onComplate: (_, partEnded) {
        if (partEnded && mounted) {
          setState(() => _playingRiwayah = null);
        }
      },
    );
  }

  TadabburCubit? _tryReadTadabbur(BuildContext context) {
    try {
      return context.read<TadabburCubit>();
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final sheetBg = isDark ? const Color(0xFF1F2428) : const Color(0xFFFFFCF5);
    final primary = context.themeColors.primary;
    final tafseerText = _resolveTafseerText(context);
    final ayahNumStr = context.isArabicLang
        ? widget.ayah.number.arabicNumber
        : '${widget.ayah.number}';
    final resolvedAyahText = _resolveActiveRiwayahAyahText(context);
    final showTajweed = context.watch<MushafQiraatCubit>().state.showTajweedColors;

    return Container(
      constraints: BoxConstraints(maxHeight: context.height * 0.84),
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
                    s.quranSurahAyahLabel(widget.ayah.surahName, ayahNumStr),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: primary,
                      fontSize: 14,
                    ),
                  ),
                ),
                const Spacer(),
                _quickActionsRow(context, resolvedAyahText),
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
                  if (_focusedDiffWord != null) ...[
                    _buildWordDiffComparisonCard(context, _focusedDiffWord!),
                    const SizedBox(height: 12),
                  ],
                  if (widget.ayahDiffWords.length > 1) ...[
                    _buildOtherDiffWordsChips(context, widget.ayahDiffWords),
                    const SizedBox(height: 12),
                  ],
                  _buildAyahTextCard(context, resolvedAyahText, showTajweed),
                  const SizedBox(height: 12),
                  _buildWordMeaningSection(context),
                  _buildTadabburSection(context, resolvedAyahText),
                  _buildMutashabihatSection(context),
                  if (tafseerText.isNotEmpty)
                    _buildTafseerCard(
                      context,
                      tafseerText,
                      title: s.quranSelectedTafseerTitle,
                    )
                  else
                    FutureBuilder<String?>(
                      future: _offlineTafseerFuture,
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

  Widget _quickActionsRow(BuildContext context, String resolvedAyahText) {
    final isMarked = context.watch<QuranCubit>().state.markedAyahs.contains(widget.ayah);
    final tadabburCubit = _tryReadTadabbur(context);
    final activeProfile = RiwayahCatalog.byType(widget.activeRiwayah);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AddBookMarkButton(
          isMarked: isMarked,
          ayah: widget.ayah,
          onDone: () {},
        ),
        if (tadabburCubit != null)
          IconButton(
            tooltip: AppStrings.of(context).tadabburAddAction,
            icon: Icon(Icons.edit_note_rounded, color: context.themeColors.primary),
            onPressed: () {
              final existingNotes = tadabburCubit.state.notesForAyah(
                widget.ayah.surahNumber,
                widget.ayah.number,
              );
              TadabburEditorSheet.show(
                context: context,
                surahNumber: widget.ayah.surahNumber,
                ayahNumber: widget.ayah.number,
                pageNumber: widget.ayah.page,
                surahName: widget.ayah.surahName,
                ayahText: resolvedAyahText,
                fontFamily: activeProfile.fontFamily,
                existing: existingNotes.isNotEmpty ? existingNotes.first : null,
              );
            },
          ),
        AudioPlayPauseButton.multible(
          startAyah: widget.ayah,
          onDone: () => Navigator.of(context).pop(),
        ),
        CopyButton(
          content: resolvedAyahText,
          onDone: () => Navigator.of(context).pop(),
        ),
        IconButton(
          tooltip: AppStrings.of(context).shareCardSheetTitle,
          icon: Icon(Icons.image_outlined, color: context.themeColors.primary),
          onPressed: () {
            final s = AppStrings.of(context);
            final ayahNumStr = context.isArabicLang
                ? widget.ayah.number.arabicNumber
                : '${widget.ayah.number}';
            final tafseer = _resolveTafseerText(context);
            ShareCardSheet.show(
              context,
              ShareCardPayload(
                type: ShareCardType.ayah,
                mainText: resolvedAyahText,
                sourceLabel: s.quranSurahAyahLabel(widget.ayah.surahName, ayahNumStr),
                badgeLabel: activeProfile.localizedName(s),
                secondaryText: tafseer.isNotEmpty ? tafseer : null,
                fontFamily: activeProfile.fontFamily,
                plainTextFallback:
                    '$resolvedAyahText\n[${widget.ayah.surahName}: ${widget.ayah.number}]',
              ),
            );
          },
        ),
        ShareButton(
          content: '$resolvedAyahText\n[${widget.ayah.surahName}: ${widget.ayah.number}]',
          onDone: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }

  Widget _buildWordDiffComparisonCard(BuildContext context, MushafWord diffWord) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final activeProfile = RiwayahCatalog.byType(widget.activeRiwayah);
    final resolvedCompare = _resolvedCompare;
    final counterpartProfile = RiwayahCatalog.byType(resolvedCompare);
    final sameImam =
        RiwayahCatalog.isSameImamPair(widget.activeRiwayah, resolvedCompare);
    final diffAccent = isDark ? const Color(0xFFE07A7A) : const Color(0xFF9E2A2B);
    final activeWord = diffWord.textFor(widget.activeRiwayah);
    final counterpartWord = diffWord.textFor(counterpartProfile.riwayah);
    final tawjeehNote = QiraatTawjeehResolver.resolve(
      word: diffWord,
      active: widget.activeRiwayah,
      compare: resolvedCompare,
      s: s,
    );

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
          const SizedBox(height: 10),
          BlocBuilder<QuranAudioButtonCubit, QuranAudioButtonState>(
            builder: (context, audioState) {
              final isPlaying = audioState is QuranAudioButtonPlayingState;
              if (!isPlaying && _playingRiwayah != null) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted && _playingRiwayah != null) {
                    setState(() => _playingRiwayah = null);
                  }
                });
              }
              final activePlaying =
                  isPlaying && _playingRiwayah == widget.activeRiwayah;
              final comparePlaying =
                  isPlaying && _playingRiwayah == resolvedCompare;
              return Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        side: BorderSide(color: context.themeColors.primary),
                        foregroundColor: context.themeColors.primary,
                      ),
                      onPressed: () =>
                          _toggleListenRiwayah(context, widget.activeRiwayah),
                      icon: Icon(
                        activePlaying
                            ? Icons.stop_rounded
                            : Icons.volume_up_rounded,
                        size: 17,
                      ),
                      label: Text(
                        activePlaying
                            ? s.quranStopListeningShort
                            : s.quranListenWithRiwayah(
                                activeProfile.localizedShortLabel(s),
                              ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        side: BorderSide(color: diffAccent),
                        foregroundColor: diffAccent,
                      ),
                      onPressed: () =>
                          _toggleListenRiwayah(context, resolvedCompare),
                      icon: Icon(
                        comparePlaying
                            ? Icons.stop_rounded
                            : Icons.volume_up_rounded,
                        size: 17,
                      ),
                      label: Text(
                        comparePlaying
                            ? s.quranStopListeningShort
                            : s.quranListenWithRiwayah(
                                counterpartProfile.localizedShortLabel(s),
                              ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          if (tawjeehNote != null && tawjeehNote.isNotEmpty) ...[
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.record_voice_over_outlined,
                        size: 16,
                        color: context.themeColors.primary,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        s.quranTawjeehTitle,
                        style: TextStyle(
                          fontSize: 11.8,
                          fontWeight: FontWeight.w800,
                          color: context.themeColors.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    tawjeehNote,
                    style: TextStyle(
                      fontSize: 13.2,
                      height: 1.55,
                      color: context.themeColors.onBackground,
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
    final activeProfile = RiwayahCatalog.byType(widget.activeRiwayah);
    final compareProfile = RiwayahCatalog.byType(_resolvedCompare);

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
              final isSelected = _focusedDiffWord?.id == w.id;
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _focusedDiffWord = w);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? context.themeColors.primary.withValues(alpha: isDark ? 0.28 : 0.14)
                        : (isDark ? const Color(0xFF2B3137) : Colors.white),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: isSelected
                          ? context.themeColors.primary
                          : Colors.amber.withValues(alpha: 0.45),
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        w.textFor(widget.activeRiwayah),
                        style: TextStyle(
                          fontFamily: activeProfile.fontFamily,
                          fontSize: 19,
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 6),
                        child: Icon(Icons.swap_horiz, size: 16, color: Colors.amber),
                      ),
                      Text(
                        w.textFor(_resolvedCompare),
                        style: TextStyle(
                          fontFamily: compareProfile.fontFamily,
                          fontSize: 19,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAyahTextCard(
    BuildContext context,
    String resolvedAyahText,
    bool showTajweed,
  ) {
    final isDark = context.isDark;
    final profile = RiwayahCatalog.byType(widget.activeRiwayah);
    final baseStyle = TextStyle(
      fontFamily: profile.fontFamily,
      fontSize: 22,
      height: 1.75,
      color: isDark ? const Color(0xFFECE8DD) : const Color(0xFF1A1A1A),
    );

    final words = showTajweed
        ? resolvedAyahText.split(' ').where((t) => t.isNotEmpty).toList()
        : const <String>[];

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF262B30) : const Color(0xFFF7F2E7),
        borderRadius: BorderRadius.circular(12),
      ),
      child: showTajweed && words.isNotEmpty
          ? Text.rich(
              TextSpan(
                children: List.generate(words.length, (i) {
                  return TajweedColorizer.buildWordSpan(
                    wordText: words[i],
                    nextWordText: i + 1 < words.length ? words[i + 1] : null,
                    baseStyle: baseStyle,
                    isDark: isDark,
                    trailingText: i + 1 < words.length ? ' ' : '',
                  );
                }),
              ),
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
            )
          : Text(
              resolvedAyahText,
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
              style: baseStyle,
            ),
    );
  }

  Widget _buildWordMeaningSection(BuildContext context) {
    final tapped = widget.tappedWord;
    if (tapped == null || tapped.isAyahEnd) return const SizedBox.shrink();
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final secondary = context.themeColors.secondary;

    return FutureBuilder<String?>(
      future: _offlineTafseerFuture,
      builder: (context, snapshot) {
        final raw = snapshot.data ?? '';
        if (raw.isEmpty) return const SizedBox.shrink();
        final gloss = QuranWordGlossParser.findGlossForWord(tapped.hafsText, raw);
        if (gloss == null) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: secondary.withValues(alpha: isDark ? 0.14 : 0.08),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: secondary.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.translate_rounded, size: 17, color: secondary),
                    const SizedBox(width: 6),
                    Text(
                      s.quranWordMeaningTitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w800,
                        color: secondary,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      s.quranWordMeaningSourceJalalayn,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: context.themeColors.onBackground.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '«${gloss.phrase}» — ${gloss.meaning}',
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.55,
                    color: context.themeColors.onBackground,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTadabburSection(BuildContext context, String resolvedAyahText) {
    final tadabburCubit = _tryReadTadabbur(context);
    if (tadabburCubit == null) return const SizedBox.shrink();
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final activeProfile = RiwayahCatalog.byType(widget.activeRiwayah);

    return BlocBuilder<TadabburCubit, TadabburState>(
      builder: (context, tState) {
        final notes = tState.notesForAyah(
          widget.ayah.surahNumber,
          widget.ayah.number,
        );
        if (notes.isEmpty) return const SizedBox.shrink();
        final note = notes.first;
        final accent = note.tag.accentColor(isDark: isDark);
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () => TadabburEditorSheet.show(
              context: context,
              surahNumber: widget.ayah.surahNumber,
              ayahNumber: widget.ayah.number,
              pageNumber: widget.ayah.page,
              surahName: widget.ayah.surahName,
              ayahText: resolvedAyahText,
              fontFamily: activeProfile.fontFamily,
              existing: note,
            ),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: isDark ? 0.14 : 0.08),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: accent.withValues(alpha: 0.35)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(note.tag.icon, size: 17, color: accent),
                      const SizedBox(width: 6),
                      Text(
                        '${s.tadabburTitle} • ${note.tag.localizedLabel(s)}',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: accent,
                        ),
                      ),
                      const Spacer(),
                      Icon(Icons.edit_outlined, size: 16, color: accent),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    note.noteText,
                    style: TextStyle(
                      fontSize: 13.8,
                      height: 1.5,
                      color: context.themeColors.onBackground,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMutashabihatSection(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final primary = context.themeColors.primary;

    return FutureBuilder<List<MutashabihEntry>>(
      future: _mutashabihatFuture,
      builder: (context, snapshot) {
        final entries = snapshot.data ?? const [];
        if (entries.isEmpty) return const SizedBox.shrink();
        final isAr = context.isArabicLang;
        final countStr = isAr ? entries.length.arabicNumber : '${entries.length}';

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            decoration: BoxDecoration(
              color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF3EFE6),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: primary.withValues(alpha: 0.25)),
            ),
            child: Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: const EdgeInsets.symmetric(horizontal: 12),
                childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                leading: Icon(Icons.difference_outlined, size: 19, color: primary),
                title: Text(
                  s.mutashabihatInAyahTitle(countStr),
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: primary,
                  ),
                ),
                children: entries.map((m) {
                  final bNum = isAr ? m.ayahB.arabicNumber : '${m.ayahB}';
                  return Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xFF282E33) : Colors.white,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                '${s.quranSurahAyahLabel(m.surahBNameAr, bNum)} • ${m.category.localizedLabel(s)}',
                                style: TextStyle(
                                  fontSize: 11.8,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                            ),
                            InkWell(
                              onTap: () {
                                context.read<QuranCubit>().goToPage(m.pageB - 1);
                                Navigator.of(context).pop();
                              },
                              child: Text(
                                s.mutashabihatOpenMushaf,
                                style: TextStyle(
                                  fontSize: 11.2,
                                  fontWeight: FontWeight.w800,
                                  color: primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        QiraatDiffHighlightedText(
                          text: m.ayahBText,
                          counterpartText: m.ayahAText,
                          fontFamily: RiwayahCatalog.hafsFontFamily,
                          fontSize: 17.5,
                          height: 1.6,
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildTafseerCard(
    BuildContext context,
    String tafseerText, {
    String? title,
  }) {
    final resolvedTitle =
        title ?? AppStrings.of(context).quranSelectedTafseerTitle;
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
    final surahs =
        model.surahs.where((s) => s.surahNumber == widget.ayah.surahNumber);
    if (surahs.isEmpty) return '';
    final ayahs =
        surahs.first.ayahsTafseer.where((a) => a.ayahNumber == widget.ayah.number);
    if (ayahs.isEmpty) return '';
    return ayahs.first.tafseerText;
  }
}
