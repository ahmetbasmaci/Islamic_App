import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/features/quran/quran.dart';

/// Unified automatic Quran search results (Direct Surah:Ayah Jump, Pages, Surahs, Ayahs)
/// with diacritic-insensitive keyword highlighting.
class QuranSearchSuggestionResultOrder extends StatelessWidget {
  final String query;
  const QuranSearchSuggestionResultOrder({super.key, required this.query});

  Ayah? _tryParseDirectSurahAyah(BuildContext context, String rawQuery) {
    final normalized = _arabicDigitsToAscii(rawQuery.trim());
    final match = RegExp(r'^(\d{1,3})\s*[:/\-]\s*(\d{1,3})$').firstMatch(normalized);
    if (match == null) return null;
    final surahNum = int.tryParse(match.group(1)!);
    final ayahNum = int.tryParse(match.group(2)!);
    if (surahNum == null || ayahNum == null || surahNum < 1 || surahNum > 114 || ayahNum < 1) {
      return null;
    }
    final ayah = context.read<QuranCubit>().getAyah(surahNum, ayahNum);
    return ayah.number > 0 ? ayah : null;
  }

  String _arabicDigitsToAscii(String input) {
    const arDigits = '٠١٢٣٤٥٦٧٨٩';
    final buf = StringBuffer();
    for (final code in input.runes) {
      final ch = String.fromCharCode(code);
      final idx = arDigits.indexOf(ch);
      buf.write(idx >= 0 ? idx.toString() : ch);
    }
    return buf.toString();
  }

  String _fmtNum(BuildContext context, int n) =>
      context.isArabicLang ? n.arabicNumber : '$n';

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const SizedBox.shrink();

    final directAyah = _tryParseDirectSurahAyah(context, trimmed);
    final searchCubit = context.read<QuranSearchCubit>();
    final pages = searchCubit.searchPages(trimmed);
    final surahs = searchCubit.searchSurahs(trimmed);
    final ayahs = searchCubit.searchAyahs(trimmed);

    if (directAyah == null && pages.isEmpty && surahs.isEmpty && ayahs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: Text(
          s.quranNoQuranSearchResults,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13.5,
            color: context.themeColors.onBackground.withValues(alpha: 0.6),
          ),
        ),
      );
    }

    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final textColor = context.themeColors.onBackground.withValues(alpha: 0.9);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (directAyah != null) ...[
          _sectionHeader(
            icon: Icons.bolt_rounded,
            iconColor: secondary,
            title: s.quranDirectAyahJump,
            textColor: primary,
          ),
          _resultCard(
            surface: surface,
            border: primary.withValues(alpha: 0.35),
            primary: primary,
            title: s.quranSurahAyahLabel(
              directAyah.surahName.removeTashkil.trim(),
              _fmtNum(context, directAyah.number),
            ),
            pageBadge: s.quranPageShortBadge(_fmtNum(context, directAyah.page)),
            body: Text(
              directAyah.text,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                fontFamily: AppFonts.kfgqpcHafs.name,
                fontSize: 18,
                height: 1.65,
                color: textColor,
              ),
            ),
            onTap: () {
              NavigatorHelper.pop(context);
              context.read<QuranCubit>().updateSelectedAyah(directAyah);
              context.read<QuranCubit>().goToPage(directAyah.page - 1);
            },
          ),
          const SizedBox(height: 12),
        ],
        if (pages.isNotEmpty) ...[
          _sectionHeader(
            icon: Icons.auto_stories_rounded,
            iconColor: secondary,
            title: s.quranSearchPagesHeader(_fmtNum(context, pages.length)),
            textColor: primary,
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: pages.length > 10 ? 10 : pages.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final pageNum = pages[index];
              final pageStr = _fmtNum(context, pageNum);
              return _resultCard(
                surface: surface,
                border: border,
                primary: primary,
                title: s.quranPageNumberLabel(pageStr),
                pageBadge: s.quranPageShortBadge(pageStr),
                onTap: () {
                  NavigatorHelper.pop(context);
                  context.read<QuranCubit>().goToPage(pageNum - 1);
                },
              );
            },
          ),
          const SizedBox(height: 12),
        ],
        if (surahs.isNotEmpty) ...[
          _sectionHeader(
            icon: Icons.menu_book_rounded,
            iconColor: secondary,
            title: s.quranSearchSurahsHeader(_fmtNum(context, surahs.length)),
            textColor: primary,
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: surahs.length > 15 ? 15 : surahs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final surah = surahs[index];
              final cleanName = surah.name.removeTashkil.trim();
              final bareName = cleanName.startsWith('سورة ')
                  ? cleanName.substring(5).trim()
                  : cleanName;
              final title = s.quranSurahPrefix(bareName);
              return _resultCard(
                surface: surface,
                border: border,
                primary: primary,
                title: s.quranSurahWithAyahCount(
                  title,
                  _fmtNum(context, surah.ayahs.length),
                ),
                pageBadge: s.quranPageShortBadge(_fmtNum(context, surah.startAtPage)),
                onTap: () {
                  NavigatorHelper.pop(context);
                  context.read<QuranCubit>().goToPage(surah.startAtPage - 1);
                },
              );
            },
          ),
          const SizedBox(height: 12),
        ],
        if (ayahs.isNotEmpty) ...[
          _sectionHeader(
            icon: Icons.menu_book_rounded,
            iconColor: secondary,
            title: s.quranSearchAyahsHeader(_fmtNum(context, ayahs.length)),
            textColor: primary,
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: ayahs.length > 35 ? 35 : ayahs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final ayah = ayahs[index];
              final cleanSurah = ayah.surahName.removeTashkil.trim();
              final bareSurah = cleanSurah.startsWith('سورة ')
                  ? cleanSurah.substring(5).trim()
                  : cleanSurah;
              final surahLabel = s.quranSurahPrefix(bareSurah);
              return _resultCard(
                surface: surface,
                border: border,
                primary: primary,
                title: s.quranSurahAyahLabel(
                  surahLabel,
                  _fmtNum(context, ayah.number),
                ),
                pageBadge: s.quranPageShortBadge(_fmtNum(context, ayah.page)),
                body: buildHighlightedArabicRichText(
                  text: ayah.text,
                  query: trimmed,
                  baseStyle: TextStyle(
                    fontFamily: AppFonts.kfgqpcHafs.name,
                    fontSize: 18,
                    height: 1.65,
                    color: textColor,
                  ),
                  highlightColor: secondary,
                  maxLines: 3,
                ),
                onTap: () {
                  NavigatorHelper.pop(context);
                  context.read<QuranCubit>().updateSelectedAyah(ayah);
                  context.read<QuranCubit>().goToPage(ayah.page - 1);
                },
              );
            },
          ),
          const SizedBox(height: 12),
        ],
      ],
    );
  }

  Widget _resultCard({
    required Color surface,
    required Color border,
    required Color primary,
    required String title,
    required String pageBadge,
    required VoidCallback onTap,
    Widget? body,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    pageBadge,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: primary,
                    ),
                  ),
                ),
              ],
            ),
            if (body != null) ...[
              const SizedBox(height: 6),
              body,
            ],
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader({
    required IconData icon,
    required Color iconColor,
    required String title,
    required Color textColor,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 18, color: iconColor),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders Arabic text while highlighting occurrences of [query] ignoring
/// tashkeel/diacritics and Hamza variants.
RichText buildHighlightedArabicRichText({
  required String text,
  required String query,
  required TextStyle baseStyle,
  required Color highlightColor,
  int maxLines = 3,
}) {
  final tokens = query
      .removeTashkil
      .trim()
      .split(RegExp(r'\s+'))
      .where((t) => t.length >= 2)
      .toList(growable: false);

  if (tokens.isEmpty) {
    return RichText(
      maxLines: maxLines,
      overflow: TextOverflow.ellipsis,
      textDirection: TextDirection.rtl,
      text: TextSpan(text: text, style: baseStyle),
    );
  }

  final words = text.split(' ');
  final spans = <TextSpan>[];
  final highlightStyle = baseStyle.copyWith(
    color: highlightColor,
    backgroundColor: highlightColor.withValues(alpha: 0.14),
    fontWeight: FontWeight.w700,
  );

  for (int i = 0; i < words.length; i++) {
    final word = words[i];
    final normalizedWord = word.removeTashkil;
    final matched = tokens.any((t) => normalizedWord.contains(t));
    spans.add(
      TextSpan(
        text: i < words.length - 1 ? '$word ' : word,
        style: matched ? highlightStyle : baseStyle,
      ),
    );
  }

  return RichText(
    maxLines: maxLines,
    overflow: TextOverflow.ellipsis,
    textDirection: TextDirection.rtl,
    text: TextSpan(children: spans),
  );
}
