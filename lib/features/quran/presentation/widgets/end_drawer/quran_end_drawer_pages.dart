import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

import '../../../quran.dart';

class QuranEndDrawerPages extends StatefulWidget {
  const QuranEndDrawerPages({super.key});

  @override
  State<QuranEndDrawerPages> createState() => _QuranEndDrawerPagesState();
}

class _QuranEndDrawerPagesState extends State<QuranEndDrawerPages> {
  BookmarkCategory? _selectedFilter;

  String _fmtNum(BuildContext context, int n) =>
      context.isArabicLang ? n.arabicNumber : '$n';

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: BlocBuilder<QuranCubit, QuranState>(
        buildWhen: (prev, curr) =>
            prev.markedPages != curr.markedPages ||
            prev.markedAyahs != curr.markedAyahs,
        builder: (context, state) {
          final markedPages = state.markedPages;
          final markedAyahs = state.markedAyahs;

          return PageView(
            controller: context.read<QuranEndDrawerCubit>().pageController,
            children: [
              _markedPagesList(context, markedPages),
              _markedAyahsList(context, markedAyahs),
            ],
          );
        },
      ),
    );
  }

  Widget _markedPagesList(BuildContext context, List<MarkedPage> markedPages) {
    final s = AppStrings.of(context);
    if (markedPages.isEmpty) {
      return _emptyState(
        context,
        icon: Icons.bookmark_border_rounded,
        title: s.quranNoSavedPages,
        subtitle: s.quranNoSavedPagesHint,
      );
    }

    final isDark = context.isDark;
    final filtered = _selectedFilter == null
        ? markedPages
        : markedPages.where((p) => p.category == _selectedFilter).toList();

    return Column(
      children: [
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.only(end: 6),
                child: ChoiceChip(
                  visualDensity: VisualDensity.compact,
                  selected: _selectedFilter == null,
                  label: Text(
                    s.bookmarkFilterAll,
                    style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                  ),
                  onSelected: (_) => setState(() => _selectedFilter = null),
                ),
              ),
              ...BookmarkCategory.values.map((cat) {
                final catColor = cat.color(isDark: isDark);
                final selected = _selectedFilter == cat;
                return Padding(
                  padding: const EdgeInsetsDirectional.only(end: 6),
                  child: ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    selected: selected,
                    selectedColor: catColor.withValues(alpha: 0.2),
                    avatar: Icon(cat.icon, size: 14, color: catColor),
                    label: Text(
                      cat.localizedLabel(s),
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: selected ? catColor : null,
                      ),
                    ),
                    onSelected: (_) => setState(
                      () => _selectedFilter = selected ? null : cat,
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: filtered.isEmpty
              ? _emptyState(
                  context,
                  icon: Icons.bookmark_border_rounded,
                  title: s.quranNoSavedPages,
                  subtitle: s.quranNoSavedPagesHint,
                )
              : QuranEndDrawerPageBodyItem(
                  itemsCount: filtered.length,
                  itemChild: (int index) {
                    final item = filtered[index];
                    final cleanSurah = item.surahName.removeTashkil.trim();
                    final bareSurah = cleanSurah.startsWith('سورة ')
                        ? cleanSurah.substring(5).trim()
                        : cleanSurah;
                    final pageStr = _fmtNum(context, item.pageNumber);
                    final juzStr = _fmtNum(context, item.juz);
                    final surahTitle = cleanSurah.isEmpty
                        ? s.quranPageNumberLabel(pageStr)
                        : s.quranSurahPrefix(bareSurah);
                    final catLabel = item.category.localizedLabel(s);

                    return QuranEndDrawerMarkedItemListTile(
                      title: surahTitle,
                      subtitle: '${s.quranJuzNumber(juzStr)} • $catLabel',
                      pageBadge: s.quranPageShortBadge(pageStr),
                      isAyah: false,
                      onTap: () => context
                          .read<QuranCubit>()
                          .openBookmarkedPage(item.pageNumber),
                      onRemove: () => context
                          .read<QuranCubit>()
                          .removeMarkedPage(item.pageNumber),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _markedAyahsList(BuildContext context, List<Ayah> markedAyahs) {
    final s = AppStrings.of(context);
    if (markedAyahs.isEmpty) {
      return _emptyState(
        context,
        icon: Icons.format_quote_rounded,
        title: s.quranNoSavedAyahs,
        subtitle: s.quranNoSavedAyahsHint,
      );
    }

    return QuranEndDrawerPageBodyItem(
      itemsCount: markedAyahs.length,
      itemChild: (int index) {
        final ayah = markedAyahs[index];
        final cleanSurah = ayah.surahName.removeTashkil.trim();
        final bareSurah = cleanSurah.startsWith('سورة ')
            ? cleanSurah.substring(5).trim()
            : cleanSurah;
        final surahTitle = s.quranSurahPrefix(bareSurah);

        return QuranEndDrawerMarkedItemListTile(
          title: ayah.text.trim(),
          subtitle: s.quranSurahAyahJuzLabel(
            surahTitle,
            _fmtNum(context, ayah.number),
            _fmtNum(context, ayah.juz),
          ),
          pageBadge: s.quranPageShortBadge(_fmtNum(context, ayah.page)),
          isAyah: true,
          onTap: () => context.read<QuranCubit>().openBookmarkedAyah(ayah),
          onRemove: () => context.read<QuranCubit>().removeMarkedAyah(ayah),
        );
      },
    );
  }

  Widget _emptyState(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final primary = context.themeColors.primary;
    final muted = context.themeColors.onBackground.withValues(alpha: 0.6);
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 28, color: primary),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: context.themeColors.onBackground,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, height: 1.5, color: muted),
            ),
          ],
        ),
      ),
    );
  }
}
