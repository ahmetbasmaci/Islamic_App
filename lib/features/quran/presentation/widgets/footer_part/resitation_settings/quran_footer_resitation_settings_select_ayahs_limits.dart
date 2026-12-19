import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';
import 'package:zad_almumin/core/widget/space/vertical_space.dart';

import '../../../../quran.dart';

class QuranFooterResitationSettingsSelectAyahsLimits extends StatelessWidget {
  const QuranFooterResitationSettingsSelectAyahsLimits({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranCubit, QuranState>(
      builder: (context, state) {
        final s = AppStrings.of(context);
        return Column(
          children: [
            _titles(context),
            VerticalSpace(AppSizes.spaceBetweanParts),
            _startEndAyahsSelector(
              context: context,
              title: s.quranFromAyah,
              ayah: context.read<QuranCubit>().getResitationSettingsAyah(isStartAyah: true),
              isStartAyah: true,
            ),
            VerticalSpace(AppSizes.spaceBetweanWidgets),
            _startEndAyahsSelector(
              context: context,
              title: s.quranToAyah,
              ayah: context.read<QuranCubit>().getResitationSettingsAyah(isStartAyah: false),
              isStartAyah: false,
            ),
          ],
        );
      },
    );
  }

  Widget _titles(BuildContext context) {
    final surahName = context
        .read<QuranCubit>()
        .getSurahByNumber(context.read<QuranCubit>().state.selectedPageInfo.surahNumber)
        .name
        .removeTashkil;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(AppStrings.of(context).quranSelectRangeLabel, style: AppStyles.bodyMediumBold(context)),
        Text(surahName, style: AppStyles.bodyMediumBold(context)),
      ],
    );
  }

  Widget _startEndAyahsSelector({
    required BuildContext context,
    required String title,
    required Ayah ayah,
    required bool isStartAyah,
  }) {
    final cubit = context.read<QuranCubit>();
    final ayahs = cubit.getAyahsDialogList(isStartAyah);
    if (ayahs.isEmpty) return const SizedBox.shrink();

    final currentNumber = ayahs.any((a) => a.number == ayah.number)
        ? ayah.number
        : ayahs.first.number;

    return Row(
      children: [
        SizedBox(
          width: 68,
          child: Text('$title:', style: AppStyles.bodyMediumBold(context)),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: AppModernDropdown<int>(
            value: currentNumber,
            compact: true,
            searchable: ayahs.length > 10,
            searchHint: AppStrings.of(context).quranSearchAyahHint,
            menuTitle: title,
            minMenuWidth: 250,
            maxMenuHeight: context.height * 0.45,
            items: ayahs
                .map(
                  (a) => AppModernDropdownItem<int>(
                    value: a.number,
                    label: '${a.number.arabicNumber} - ${a.text.trim()}',
                    searchKeywords: '${a.number} ${a.text}',
                  ),
                )
                .toList(),
            onChanged: (selectedNumber) {
              final chosen = ayahs.firstWhere(
                (a) => a.number == selectedNumber,
                orElse: () => ayahs.first,
              );
              if (isStartAyah) {
                cubit.updateResitationSettingsStartAyah(chosen);
              } else {
                cubit.updateResitationSettingsEndAyah(chosen);
              }
            },
          ),
        ),
      ],
    );
  }
}
