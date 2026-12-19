import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';

import '../../../../quran.dart';

class QuranSelectSurahDropDown extends StatelessWidget {
  const QuranSelectSurahDropDown({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranCubit, QuranState>(
      buildWhen: (prev, curr) =>
          prev.selectedPageInfo.surahName != curr.selectedPageInfo.surahName ||
          prev.selectedPageInfo.surahNumber != curr.selectedPageInfo.surahNumber,
      builder: (context, state) {
        final cubit = context.read<QuranCubit>();
        final surahs = cubit.allSurahs;
        if (surahs.isEmpty) {
          return const SizedBox.shrink();
        }

        final selectedName = state.selectedPageInfo.surahName;
        final matchingSurah = surahs.firstWhere(
          (s) => s.name == selectedName || s.number == state.selectedPageInfo.surahNumber,
          orElse: () => surahs.first,
        );
        final s = AppStrings.of(context);
        final primary = context.themeColors.primary;

        return AppModernDropdown<String>(
          value: matchingSurah.name,
          preferOpenUpward: true,
          compact: true,
          searchable: true,
          searchHint: s.quranSearchSurahHint,
          leadingIcon: Icons.menu_book_rounded,
          menuTitle: s.quranSelectSurahTitle,
          minMenuWidth: 230,
          maxMenuHeight: context.height * 0.48,
          onChanged: (newVal) => cubit.updateCurrentPageInfoBySurahName(newVal),
          items: surahs
              .map(
                (surah) => AppModernDropdownItem<String>(
                  value: surah.name,
                  label: surah.name.removeTashkil,
                  subtitle: s.quranPageShortBadge(
                    context.isArabicLang
                        ? surah.startAtPage.arabicNumber
                        : '${surah.startAtPage}',
                  ),
                  searchKeywords: '${surah.number} ${surah.name}',
                  leading: Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      surah.number.arabicNumber,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                  ),
                ),
              )
              .toList(),
        );
      },
    );
  }
}
