import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';

import '../../../quran/quran.dart';
import '../cubit/qiraat_guide_cubit.dart';

class QiraatGuidePage extends StatefulWidget {
  final int? initialSurahNumber;
  final int initialTabIndex;

  const QiraatGuidePage({
    super.key,
    this.initialSurahNumber,
    this.initialTabIndex = 0,
  });

  @override
  State<QiraatGuidePage> createState() => _QiraatGuidePageState();
}

class _QiraatGuidePageState extends State<QiraatGuidePage>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 2,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 1),
    );
    context.read<QiraatGuideCubit>().init(initialSurahNumber: widget.initialSurahNumber);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _openPageInMushaf(BuildContext context, int pageNumber) {
    context.read<QuranCubit>().goToPage(pageNumber - 1);
    NavigatorHelper.pushReplacementNamed(AppRoutes.quran);
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isDark = context.isDark;
    final primary = context.themeColors.primary;
    final surface = context.theme.colorScheme.surface;
    final cardSurface = context.theme.cardTheme.color ??
        (isDark ? const Color(0xFF1A201D) : const Color(0xFFFFFDF9));

    return Scaffold(
      backgroundColor: surface,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => NavigatorHelper.pop(context),
        ),
        title: Text(strings.qiraatGuideTitle),
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: primary,
          labelColor: primary,
          tabs: [
            Tab(text: strings.qiraatTabWordDiffs),
            Tab(text: strings.qiraatTabPrinciplesBook),
          ],
        ),
      ),
      body: BlocBuilder<QiraatGuideCubit, QiraatGuideState>(
        builder: (context, state) {
          return Column(
            children: [
              _buildQariPairsStrip(context, state, primary, cardSurface),
              Expanded(
                child: state.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildSurahDiffsTab(context, state, primary, cardSurface),
                          _buildPrinciplesTab(context, state, primary, cardSurface),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildQariPairsStrip(
    BuildContext context,
    QiraatGuideState state,
    Color primary,
    Color cardSurface,
  ) {
    final strings = AppStrings.of(context);
    return SizedBox(
      height: 76,
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        scrollDirection: Axis.horizontal,
        itemCount: state.qariPairs.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final pair = state.qariPairs[index];
          final isSelected = pair.id == state.selectedQariId;
          return Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? primary.withValues(alpha: 0.14)
                  : cardSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isSelected
                    ? primary
                    : context.theme.dividerColor.withValues(alpha: 0.5),
                width: isSelected ? 1.4 : 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      pair.imamName(strings),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: pair.isAvailable
                            ? (isSelected ? primary : context.themeColors.onBackground)
                            : Colors.grey,
                      ),
                    ),
                    if (!pair.isAvailable) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          strings.qiraatComingSoon,
                          style: const TextStyle(fontSize: 10, color: Colors.grey),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${pair.firstRawi(strings)}  ⟷  ${pair.secondRawi(strings)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: context.themeColors.onBackground.withValues(alpha: 0.68),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildSurahDiffsTab(
    BuildContext context,
    QiraatGuideState state,
    Color primary,
    Color cardSurface,
  ) {
    final strings = AppStrings.of(context);
    final isAr = context.isArabicLang;
    final cubit = context.read<QiraatGuideCubit>();
    final activeRiwayah = context.watch<MushafQiraatCubit>().state.activeRiwayah;
    final filtered = state.filteredWordDiffs;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                flex: 3,
                child: AppModernDropdown<int?>(
                  value: state.selectedSurahNumber,
                  searchable: true,
                  searchHint: strings.qiraatSearchSurahHint,
                  leadingIcon: Icons.menu_book_rounded,
                  menuTitle: strings.qiraatSelectSurahTitle,
                  minMenuWidth: 240,
                  maxMenuHeight: context.height * 0.5,
                  items: [
                    AppModernDropdownItem<int?>(
                      value: null,
                      label: strings.qiraatAllSurahsLabel,
                    ),
                    ...state.surahsWithDiffs.map(
                      (s) => AppModernDropdownItem<int?>(
                        value: s.surahNumber,
                        label: strings.appSurahWithName(s.surahNameAr),
                        subtitle: strings.qiraatDiffWordsCount(
                          isAr ? s.diffWordsCount.arabicNumber : s.diffWordsCount.toString(),
                        ),
                        searchKeywords: '${s.surahNumber} ${s.surahNameAr}',
                      ),
                    ),
                  ],
                  onChanged: (val) => cubit.selectSurah(val),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: TextField(
                  onChanged: cubit.updateSearchQuery,
                  decoration: InputDecoration(
                    hintText: strings.qiraatSearchWordOrAyahHint,
                    prefixIcon: const Icon(Icons.search_rounded, size: 18),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text(strings.qiraatNoMatchingWords))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (context, index) => _buildWordDiffCard(
                    context,
                    filtered[index],
                    activeRiwayah,
                    primary,
                    cardSurface,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildWordDiffCard(
    BuildContext context,
    WordDiffEntry item,
    QiraahRiwayah activeRiwayah,
    Color primary,
    Color cardSurface,
  ) {
    final strings = AppStrings.of(context);
    final isAr = context.isArabicLang;
    final isDark = context.isDark;
    final diffAccent = isDark ? const Color(0xFFE07A7A) : const Color(0xFF9E2A2B);
    final isShubahActive = activeRiwayah == QiraahRiwayah.shubahAsim;
    final formattedAyah = isAr ? item.ayahNumber.arabicNumber : item.ayahNumber.toString();
    final formattedPage = isAr ? item.page.arabicNumber : item.page.toString();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: context.theme.dividerColor.withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  strings.qiraatSurahAyahHeader(item.surahNameAr, formattedAyah),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: primary,
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                ),
                onPressed: () => _openPageInMushaf(context, item.page),
                icon: const Icon(Icons.menu_book_outlined, size: 16),
                label: Text(strings.qiraatPageShort(formattedPage)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _wordPill(
                  context: context,
                  label: strings.qiraatRawiHafs,
                  word: item.hafsWord,
                  fontFamily: RiwayahCatalog.hafsFontFamily,
                  accent: isShubahActive ? diffAccent : primary,
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.compare_arrows_rounded, size: 20),
              ),
              Expanded(
                child: _wordPill(
                  context: context,
                  label: strings.qiraatRawiShubah,
                  word: item.shubahWord,
                  fontFamily: RiwayahCatalog.shubahFontFamily,
                  accent: isShubahActive ? primary : diffAccent,
                ),
              ),
            ],
          ),
          if (item.pronunciationNote.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              item.pronunciationNote,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.55,
                color: context.themeColors.onBackground.withValues(alpha: 0.88),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _wordPill({
    required BuildContext context,
    required String label,
    required String word,
    required String fontFamily,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: accent),
          ),
          const SizedBox(height: 4),
          Text(
            word,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              fontFamily: fontFamily,
              fontSize: 23,
              height: 1.35,
              color: context.themeColors.onBackground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPrinciplesTab(
    BuildContext context,
    QiraatGuideState state,
    Color primary,
    Color cardSurface,
  ) {
    final strings = AppStrings.of(context);
    final isAr = context.isArabicLang;
    final isDark = context.isDark;
    final diffAccent = isDark ? const Color(0xFFE07A7A) : const Color(0xFF9E2A2B);

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
      itemCount: state.principles.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final rule = state.principles[index];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardSurface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: context.theme.dividerColor.withValues(alpha: 0.45),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      rule.title(strings),
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      rule.category(strings),
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: primary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                rule.explanation(strings),
                style: TextStyle(
                  fontSize: 14,
                  height: 1.6,
                  color: context.themeColors.onBackground.withValues(alpha: 0.88),
                ),
              ),
              if (rule.examples.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: rule.examples.map((ex) {
                    return InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => _openPageInMushaf(context, ex.pageNumber),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: primary.withValues(alpha: 0.22)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ex.hafsWord,
                              textDirection: TextDirection.rtl,
                              style: const TextStyle(
                                fontFamily: RiwayahCatalog.hafsFontFamily,
                                fontSize: 19,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: Icon(Icons.arrow_forward_rounded, size: 14, color: diffAccent),
                            ),
                            Text(
                              ex.shubahWord,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: RiwayahCatalog.shubahFontFamily,
                                fontSize: 19,
                                color: diffAccent,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '(${ex.surahRef(strings, isArabic: isAr)})',
                              style: TextStyle(
                                fontSize: 11,
                                color: context.themeColors.onBackground.withValues(alpha: 0.65),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
