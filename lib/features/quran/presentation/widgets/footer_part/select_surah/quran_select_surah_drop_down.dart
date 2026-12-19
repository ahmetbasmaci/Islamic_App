import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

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

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: context.themeColors.primary.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: context.themeColors.primary.withValues(alpha: 0.14),
            ),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<String>(
              isExpanded: true,
              isDense: true,
              items: surahs
                  .map(
                    (item) => DropdownMenuItem<String>(
                      value: item.name,
                      child: QuranSeelctSurahDropDownMenuItem(surah: item),
                    ),
                  )
                  .toList(),
              value: matchingSurah.name,
              menuMaxHeight: context.height * .35,
              onChanged: (newVal) {
                if (newVal != null) {
                  cubit.updateCurrentPageInfoBySurahName(newVal);
                }
              },
            ),
          ),
        );
      },
    );
  }
}
