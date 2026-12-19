import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/features/quran/quran.dart';

/// Unified automatic search results across Pages, Surahs, and Ayahs
/// (no manual filter chips required).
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
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (pages.isNotEmpty) ...[
          _sectionHeader(
            context,
            icon: Icons.auto_stories_rounded,
            title: 'الصفحات (${pages.length.arabicNumber})',
            color: primary,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: pages.take(12).map((pageNum) {
              return ActionChip(
                backgroundColor: surface,
                side: BorderSide(color: border),
                label: Text(
                  'صفحة ${pageNum.arabicNumber}',
                  style: TextStyle(fontWeight: FontWeight.w700, color: primary),
                ),
                onPressed: () {
                  NavigatorHelper.pop(context);
                  context.read<QuranCubit>().goToPage(pageNum - 1);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
        ],
        if (surahs.isNotEmpty) ...[
          _sectionHeader(
            context,
            icon: Icons.menu_book_rounded,
            title: 'السور (${surahs.length.arabicNumber})',
            color: primary,
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: surahs.take(15).map((surah) {
              return ActionChip(
                backgroundColor: surface,
                side: BorderSide(color: border),
                label: Text(
                  '${surah.name.removeTashkil} • ص ${surah.startAtPage.arabicNumber}',
                  style: TextStyle(fontWeight: FontWeight.w600, color: primary),
                ),
                onPressed: () {
                  NavigatorHelper.pop(context);
                  context.read<QuranCubit>().goToPage(surah.startAtPage - 1);
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),
        ],
        if (ayahs.isNotEmpty) ...[
          _sectionHeader(
            context,
            icon: Icons.format_quote_rounded,
            title: 'الآيات (${ayahs.length.arabicNumber})',
            color: primary,
          ),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: ayahs.length > 35 ? 35 : ayahs.length,
            separatorBuilder: (_, __) => const SizedBox(height: 8),
            itemBuilder: (context, index) {
              final ayah = ayahs[index];
              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  NavigatorHelper.pop(context);
                  context.read<QuranCubit>().updateSelectedAyah(ayah);
                  context.read<QuranCubit>().goToPage(ayah.page - 1);
                },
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
                      Text(
                        ayah.text,
                        textDirection: TextDirection.rtl,
                        style: TextStyle(
                          fontFamily: AppFonts.kfgqpcHafs.name,
                          fontSize: 21,
                          height: 1.65,
                          color: context.themeColors.onBackground,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text(
                            '${ayah.surahName.removeTashkil} • آية ${ayah.number.arabicNumber}',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: primary,
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'ص ${ayah.page.arabicNumber}',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }

  Widget _sectionHeader(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color color,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 17, color: color),
          const SizedBox(width: 6),
          Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}
