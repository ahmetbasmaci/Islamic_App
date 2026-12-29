import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

import '../../../domain/entities/mushaf_page_layout.dart';
import '../../../domain/entities/qiraah_riwayah.dart';
import '../../cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';
import '../../cubit/quran/quran_cubit.dart';
import 'qiraat_diff_highlighter.dart';

class MushafPageDiffsSheet extends StatefulWidget {
  final int currentPage;

  const MushafPageDiffsSheet({super.key, required this.currentPage});

  static Future<void> show(BuildContext context, int currentPage) {
    final qiraatCubit = context.read<MushafQiraatCubit>();
    final quranCubit = context.read<QuranCubit>();
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: qiraatCubit),
          BlocProvider.value(value: quranCubit),
        ],
        child: MushafPageDiffsSheet(currentPage: currentPage),
      ),
    );
  }

  @override
  State<MushafPageDiffsSheet> createState() => _MushafPageDiffsSheetState();
}

class _MushafPageDiffsSheetState extends State<MushafPageDiffsSheet> {
  bool _showAllQuran = false;
  late Future<List<AyahDiffSummary>> _diffsFuture;

  @override
  void initState() {
    super.initState();
    _loadDiffs();
  }

  void _loadDiffs() {
    final cubit = context.read<MushafQiraatCubit>();
    _diffsFuture = _showAllQuran
        ? cubit.getAllDiffs(
            primary: cubit.state.activeRiwayah,
            secondary: cubit.state.compareRiwayah,
          )
        : cubit.getPageDiffs(
            widget.currentPage,
            primary: cubit.state.activeRiwayah,
            secondary: cubit.state.compareRiwayah,
          );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final sheetBg = AppThemes.cardSurface(context.theme.brightness);
    final primary = context.themeColors.primary;
    final qState = context.watch<MushafQiraatCubit>().state;
    final activeRiwayah = qState.activeRiwayah;
    final compareRiwayah = qState.compareRiwayah;
    final activeProfile = RiwayahCatalog.byType(activeRiwayah);
    final counterpartProfile = RiwayahCatalog.byType(compareRiwayah);
    final pageNumStr = context.isArabicLang
        ? widget.currentPage.arabicNumber
        : '${widget.currentPage}';

    return Container(
      height: context.height * 0.78,
      decoration: BoxDecoration(
        color: sheetBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      ),
      child: Column(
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
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
            child: Row(
              children: [
                Icon(Icons.compare_arrows_rounded, color: primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.quranDiffsBetweenRiwayahsTitle(
                      counterpartProfile.localizedShortLabel(s),
                      activeProfile.localizedShortLabel(s),
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: Text(s.quranThisPageChip(pageNumStr)),
                    selected: !_showAllQuran,
                    onSelected: (_) {
                      setState(() {
                        _showAllQuran = false;
                        _loadDiffs();
                      });
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ChoiceChip(
                    label: Text(s.quranWholeMushafDiffsChip),
                    selected: _showAllQuran,
                    onSelected: (_) {
                      setState(() {
                        _showAllQuran = true;
                        _loadDiffs();
                      });
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Divider(height: 1),
          Expanded(
            child: FutureBuilder<List<AyahDiffSummary>>(
              future: _diffsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final diffs = snapshot.data ?? const [];
                if (diffs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        s.quranNoDiffsOnPage,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 15),
                      ),
                    ),
                  );
                }
                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: diffs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = diffs[index];
                    return _diffSummaryCard(context, item, activeRiwayah, compareRiwayah);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _diffSummaryCard(
    BuildContext context,
    AyahDiffSummary item,
    QiraahRiwayah activeRiwayah,
    QiraahRiwayah compareRiwayah,
  ) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final primary = context.themeColors.primary;
    final diffAccent = AppThemes.diffAccent(context.theme.brightness);

    final activeProfile = RiwayahCatalog.byType(activeRiwayah);
    final counterpartProfile = RiwayahCatalog.byType(compareRiwayah);
    final firstLabel = activeProfile.localizedName(s);
    final secondLabel = counterpartProfile.localizedName(s);
    final firstText = item.primaryRiwayah == activeRiwayah ? item.primaryAyah : item.secondaryAyah;
    final secondText = item.primaryRiwayah == activeRiwayah ? item.secondaryAyah : item.primaryAyah;
    final firstFont = activeProfile.fontFamily;
    final secondFont = counterpartProfile.fontFamily;
    final diffPairs = QiraatDiffHighlighter.extractDiffPairs(firstText, secondText);
    final ayahNumStr = context.isArabicLang ? item.ayahNumber.arabicNumber : '${item.ayahNumber}';
    final pageNumStr = context.isArabicLang ? item.page.arabicNumber : '${item.page}';
    final diffCountStr = context.isArabicLang ? item.diffCount.arabicNumber : '${item.diffCount}';

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () {
        if (item.page != widget.currentPage) {
          context.read<QuranCubit>().goToPage(item.page - 1);
        }
        Navigator.of(context).pop();
      },
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF272C31) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: primary.withValues(alpha: 0.2)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Text(
                  s.quranSurahAyahLabel(
                    s.quranSurahPrefix(item.surahNameAr),
                    ayahNumStr,
                  ),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: primary,
                    fontSize: 13,
                  ),
                ),
                const Spacer(),
                Text(
                  s.quranPageDiffSummary(pageNumStr, diffCountStr),
                  style: TextStyle(fontSize: 12, color: diffAccent),
                ),
              ],
            ),
            if (diffPairs.isNotEmpty) ...[
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: diffPairs
                    .map(
                      (pair) => Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: diffAccent.withValues(alpha: isDark ? 0.18 : 0.08),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: diffAccent.withValues(alpha: 0.35),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              pair.firstWord,
                              style: TextStyle(
                                fontFamily: firstFont,
                                fontSize: 15,
                                color: diffAccent,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 5),
                              child: Icon(
                                Icons.compare_arrows_rounded,
                                size: 14,
                                color: diffAccent.withValues(alpha: 0.8),
                              ),
                            ),
                            Text(
                              pair.secondWord,
                              style: TextStyle(
                                fontFamily: secondFont,
                                fontSize: 15,
                                color: primary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ],
            const SizedBox(height: 10),
            Text(
              firstLabel,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: primary),
            ),
            const SizedBox(height: 2),
            QiraatDiffHighlightedText(
              text: firstText,
              counterpartText: secondText,
              fontFamily: firstFont,
              highlightColor: diffAccent,
            ),
            const Divider(height: 16),
            Text(
              secondLabel,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: diffAccent),
            ),
            const SizedBox(height: 2),
            QiraatDiffHighlightedText(
              text: secondText,
              counterpartText: firstText,
              fontFamily: secondFont,
              highlightColor: diffAccent,
            ),
          ],
        ),
      ),
    );
  }
}
