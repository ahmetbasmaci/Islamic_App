import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/features/quran/quran.dart';

/// Unified automatic Quran search results (Pages, Surahs, Ayahs) styled
/// identically to the instant Tafseer search result cards.
class QuranSearchSuggestionResultOrder extends StatelessWidget {
  final String query;
  const QuranSearchSuggestionResultOrder({super.key, required this.query});

  @override
  Widget build(BuildContext context) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const SizedBox.shrink();

    final searchCubit = context.read<QuranSearchCubit>();
    final pages = searchCubit.searchPages(trimmed);
    final surahs = searchCubit.searchSurahs(trimmed);
    final ayahs = searchCubit.searchAyahs(trimmed);

    if (pages.isEmpty && surahs.isEmpty && ayahs.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 16),
        child: Text(
          'لا توجد نتائج مطابقة في القرآن الكريم',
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

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pages.isNotEmpty) ...[
          _sectionHeader(
            icon: Icons.auto_stories_rounded,
            iconColor: secondary,
            title: 'الصفحات (${pages.length.arabicNumber} نتيجة)',
            textColor: primary,
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: pages.length > 10 ? 10 : pages.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final pageNum = pages[index];
              return _resultCard(
                surface: surface,
                border: border,
                primary: primary,
                title: 'صفحة ${pageNum.arabicNumber}',
                pageBadge: 'ص ${pageNum.arabicNumber}',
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
            title: 'السور (${surahs.length.arabicNumber} نتيجة)',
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
              final title = cleanName.startsWith('سورة') ? cleanName : 'سورة $cleanName';
              return _resultCard(
                surface: surface,
                border: border,
                primary: primary,
                title: '$title • ${surah.ayahs.length.arabicNumber} آية',
                pageBadge: 'ص ${surah.startAtPage.arabicNumber}',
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
            title: 'القرآن الكريم (بحث فوري • ${ayahs.length.arabicNumber} نتيجة)',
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
              final surahLabel = cleanSurah.startsWith('سورة') ? cleanSurah : 'سورة $cleanSurah';
              return _resultCard(
                surface: surface,
                border: border,
                primary: primary,
                title: '$surahLabel • آية ${ayah.number.arabicNumber}',
                pageBadge: 'ص ${ayah.page.arabicNumber}',
                body: Text(
                  ayah.text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: AppFonts.kfgqpcHafs.name,
                    fontSize: 18,
                    height: 1.65,
                    color: context.themeColors.onBackground.withValues(alpha: 0.9),
                  ),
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
