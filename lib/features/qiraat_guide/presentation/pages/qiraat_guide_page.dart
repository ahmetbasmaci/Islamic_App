import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';

import '../../../quran/quran.dart';
import '../cubit/qiraat_guide_cubit.dart';

/// Streamlined, calm Qira'at Guide following UI/UX Pro Max decluttering rules:
/// - Single Active Pair Selector card (replaces stacked Qari strip + 7 chips!)
/// - Clean Pair Picker bottom sheet with Imam quick pairs & free Any-2 picker
/// - Info button (ⓘ) moves the Qira'at system explainer out of the scroll list
/// - Progressive disclosure search bar toggles smoothly only when needed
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
  bool _showSearch = false;
  final TextEditingController _searchController = TextEditingController();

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
    _searchController.dispose();
    super.dispose();
  }

  void _openPageInMushaf(BuildContext context, int pageNumber) {
    context.read<QuranCubit>().goToPage(pageNumber - 1);
    NavigatorHelper.pushReplacementNamed(AppRoutes.quran);
  }

  void _showSystemInfoDialog(BuildContext context) {
    final s = AppStrings.of(context);
    final primary = context.theme.colorScheme.primary;
    showDialog<void>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        icon: Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: 0.12),
            shape: BoxShape.circle,
          ),
          child: Icon(Icons.school_outlined, color: primary, size: 26),
        ),
        title: Text(
          s.riwayahSystemInfoTitle,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16.5, fontWeight: FontWeight.w800),
        ),
        content: Text(
          s.riwayahSystemInfoBody,
          style: const TextStyle(fontSize: 13.5, height: 1.65),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: Text(s.done),
          ),
        ],
      ),
    );
  }

  void _showPairPickerSheet(BuildContext context, QiraatGuideState state) {
    final cubit = context.read<QiraatGuideCubit>();
    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: const _GuidePairPickerSheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final primary = context.theme.colorScheme.primary;
    final surface = context.theme.colorScheme.surface;
    final cardSurface = AppThemes.cardSurface(context.theme.brightness);
    final hairline = AppThemes.hairlineBorder(context.theme.brightness);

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
        actions: [
          IconButton(
            tooltip: strings.riwayahSystemInfoTitle,
            icon: const Icon(Icons.info_outline_rounded),
            onPressed: () => _showSystemInfoDialog(context),
          ),
        ],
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
              _buildCompactPairCard(context, state, primary, cardSurface, hairline),
              Expanded(
                child: state.isLoading
                    ? const Center(child: CircularProgressIndicator())
                    : TabBarView(
                        controller: _tabController,
                        children: [
                          _buildSurahDiffsTab(
                            context,
                            state,
                            primary,
                            cardSurface,
                            hairline,
                          ),
                          _buildPrinciplesTab(
                            context,
                            state,
                            primary,
                            cardSurface,
                            hairline,
                          ),
                        ],
                      ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCompactPairCard(
    BuildContext context,
    QiraatGuideState state,
    Color primary,
    Color cardSurface,
    Color hairline,
  ) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final diffAccent = isDark ? const Color(0xFFE08B8B) : const Color(0xFF9E2A2B);
    final pProfile = RiwayahCatalog.byType(state.primaryRiwayah);
    final sProfile = RiwayahCatalog.byType(state.secondaryRiwayah);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Material(
        color: cardSurface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            HapticFeedback.selectionClick();
            _showPairPickerSheet(context, state);
          },
          child: Container(
            constraints: const BoxConstraints(minHeight: 54),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: hairline),
            ),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.compare_arrows_rounded, size: 19, color: primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          pProfile.localizedShortLabel(s),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: primary,
                          ),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                        child: Icon(
                          Icons.swap_horiz_rounded,
                          size: 18,
                          color: context.theme.colorScheme.onSurface.withValues(alpha: 0.5),
                        ),
                      ),
                      Flexible(
                        child: Text(
                          sProfile.localizedShortLabel(s),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            color: diffAccent,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: isDark ? 0.18 : 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        s.qiraatChangePairShort,
                        style: TextStyle(
                          fontSize: 11.8,
                          fontWeight: FontWeight.w700,
                          color: primary,
                        ),
                      ),
                      const SizedBox(width: 2),
                      Icon(Icons.keyboard_arrow_down_rounded, size: 16, color: primary),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSurahDiffsTab(
    BuildContext context,
    QiraatGuideState state,
    Color primary,
    Color cardSurface,
    Color hairline,
  ) {
    final strings = AppStrings.of(context);
    final isAr = context.isArabicLang;
    final cubit = context.read<QiraatGuideCubit>();
    final filtered = state.filteredWordDiffs;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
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
              const SizedBox(width: 8),
              Material(
                color: _showSearch ? primary.withValues(alpha: 0.14) : cardSurface,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () {
                    setState(() {
                      _showSearch = !_showSearch;
                      if (!_showSearch) {
                        _searchController.clear();
                        cubit.updateSearchQuery('');
                      }
                    });
                  },
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: _showSearch ? primary : hairline,
                      ),
                    ),
                    child: Icon(
                      _showSearch ? Icons.close_rounded : Icons.search_rounded,
                      color: _showSearch
                          ? primary
                          : context.theme.colorScheme.onSurface.withValues(alpha: 0.72),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: _showSearch
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    controller: _searchController,
                    autofocus: true,
                    onChanged: cubit.updateSearchQuery,
                    decoration: InputDecoration(
                      hintText: strings.qiraatSearchWordOrAyahHint,
                      prefixIcon: const Icon(Icons.search_rounded, size: 19),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
        Expanded(
          child: filtered.isEmpty
              ? Center(child: Text(strings.qiraatNoMatchingWords))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (context, index) => _buildWordDiffCard(
                    context,
                    filtered[index],
                    state.primaryRiwayah,
                    state.secondaryRiwayah,
                    primary,
                    cardSurface,
                    hairline,
                  ),
                ),
        ),
      ],
    );
  }

  Widget _buildWordDiffCard(
    BuildContext context,
    WordDiffEntry item,
    QiraahRiwayah primaryRiwayah,
    QiraahRiwayah secondaryRiwayah,
    Color primary,
    Color cardSurface,
    Color hairline,
  ) {
    final strings = AppStrings.of(context);
    final isAr = context.isArabicLang;
    final isDark = context.isDark;
    final diffAccent = isDark ? const Color(0xFFE08B8B) : const Color(0xFF9E2A2B);
    final pProfile = RiwayahCatalog.byType(primaryRiwayah);
    final sProfile = RiwayahCatalog.byType(secondaryRiwayah);
    final formattedAyah = isAr ? item.ayahNumber.arabicNumber : item.ayahNumber.toString();
    final formattedPage = isAr ? item.page.arabicNumber : item.page.toString();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardSurface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: hairline),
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
                    fontWeight: FontWeight.w800,
                    fontSize: 13.2,
                    color: primary,
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
                onPressed: () => _openPageInMushaf(context, item.page),
                icon: const Icon(Icons.menu_book_outlined, size: 15),
                label: Text(
                  strings.qiraatPageShort(formattedPage),
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _wordPill(
                  context: context,
                  label: pProfile.localizedShortLabel(strings),
                  word: item.primaryWord,
                  fontFamily: pProfile.fontFamily,
                  accent: primary,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Icon(
                  Icons.compare_arrows_rounded,
                  size: 18,
                  color: context.theme.colorScheme.onSurface.withValues(alpha: 0.45),
                ),
              ),
              Expanded(
                child: _wordPill(
                  context: context,
                  label: sProfile.localizedShortLabel(strings),
                  word: item.secondaryWord,
                  fontFamily: sProfile.fontFamily,
                  accent: diffAccent,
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
                fontSize: 13,
                height: 1.6,
                color: context.theme.colorScheme.onSurface.withValues(alpha: 0.85),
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: accent),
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
              color: context.theme.colorScheme.onSurface,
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
    Color hairline,
  ) {
    final strings = AppStrings.of(context);
    final isAr = context.isArabicLang;
    final isDark = context.isDark;
    final diffAccent = isDark ? const Color(0xFFE08B8B) : const Color(0xFF9E2A2B);
    final isNafi = state.selectedQariId == 'nafi';
    final fontA = isNafi ? RiwayahCatalog.warshFontFamily : RiwayahCatalog.hafsFontFamily;
    final fontB = isNafi ? RiwayahCatalog.qalunFontFamily : RiwayahCatalog.shubahFontFamily;
    final imamLabel = isNafi ? strings.qiraatImamNafi : strings.qiraatImamAsim;

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      itemCount: state.principles.length + 1,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        if (index == 0) {
          return Padding(
            padding: const EdgeInsetsDirectional.only(start: 4, bottom: 2),
            child: Row(
              children: [
                Icon(Icons.auto_stories_rounded, size: 17, color: primary),
                const SizedBox(width: 6),
                Text(
                  imamLabel,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: primary,
                  ),
                ),
              ],
            ),
          );
        }
        final rule = state.principles[index - 1];
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardSurface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: hairline),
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
                        fontWeight: FontWeight.w800,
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
                        fontWeight: FontWeight.w700,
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
                  fontSize: 13.8,
                  height: 1.65,
                  color: context.theme.colorScheme.onSurface.withValues(alpha: 0.86),
                ),
              ),
              if (rule.examples.isNotEmpty) ...[
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: rule.examples.map((ex) {
                    return InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () => _openPageInMushaf(context, ex.pageNumber),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: primary.withValues(alpha: 0.22)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              ex.hafsWord,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(fontFamily: fontA, fontSize: 19),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 6),
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                size: 14,
                                color: diffAccent,
                              ),
                            ),
                            Text(
                              ex.shubahWord,
                              textDirection: TextDirection.rtl,
                              style: TextStyle(
                                fontFamily: fontB,
                                fontSize: 19,
                                color: diffAccent,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '(${ex.surahRef(strings, isArabic: isAr)})',
                              style: TextStyle(
                                fontSize: 11,
                                color: context.theme.colorScheme.onSurface
                                    .withValues(alpha: 0.65),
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

class _GuidePairPickerSheet extends StatelessWidget {
  const _GuidePairPickerSheet();

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final primary = context.theme.colorScheme.primary;
    final diffAccent = isDark ? const Color(0xFFE08B8B) : const Color(0xFF9E2A2B);
    final sheetBg = AppThemes.cardSurface(context.theme.brightness);
    final hairline = AppThemes.hairlineBorder(context.theme.brightness);

    return BlocBuilder<QiraatGuideCubit, QiraatGuideState>(
      builder: (context, state) {
        final cubit = context.read<QiraatGuideCubit>();
        return Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: context.theme.colorScheme.onSurface.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    s.qiraatPresetImamPairsTitle,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: primary),
                  ),
                  const SizedBox(height: 10),
                  ...state.qariPairs.where((q) => q.isAvailable).map((pair) {
                    final active = pair.primaryRiwayah == state.primaryRiwayah &&
                        pair.secondaryRiwayah == state.secondaryRiwayah;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          cubit.selectQariPair(pair.id);
                          Navigator.of(context).pop();
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          decoration: BoxDecoration(
                            color: active
                                ? primary.withValues(alpha: isDark ? 0.2 : 0.1)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: active ? primary : hairline,
                              width: active ? 1.6 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      pair.imamName(s),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: active
                                            ? primary
                                            : context.theme.colorScheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${pair.firstRawi(s)}  ⇄  ${pair.secondRawi(s)}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: context.theme.colorScheme.onSurface
                                            .withValues(alpha: 0.7),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                active
                                    ? Icons.check_circle_rounded
                                    : Icons.arrow_forward_ios_rounded,
                                size: active ? 20 : 14,
                                color: active ? primary : hairline,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                  const SizedBox(height: 12),
                  Text(
                    s.qiraatCustomPairTitle,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: diffAccent,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: RiwayahCatalog.all.map((p) {
                      final sel = p.riwayah == state.primaryRiwayah;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChoiceChip(
                            selected: sel,
                            selectedColor: primary.withValues(alpha: 0.18),
                            label: Text(
                              p.localizedShortLabel(s),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                            onSelected: (_) => cubit.selectCustomPair(
                              p.riwayah,
                              state.secondaryRiwayah == p.riwayah
                                  ? state.primaryRiwayah
                                  : state.secondaryRiwayah,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: RiwayahCatalog.all
                        .where((p) => p.riwayah != state.primaryRiwayah)
                        .map((p) {
                      final sel = p.riwayah == state.secondaryRiwayah;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: ChoiceChip(
                            selected: sel,
                            selectedColor: diffAccent.withValues(alpha: 0.18),
                            label: Text(
                              p.localizedShortLabel(s),
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                            ),
                            onSelected: (_) {
                              cubit.selectCustomPair(state.primaryRiwayah, p.riwayah);
                              Navigator.of(context).pop();
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
