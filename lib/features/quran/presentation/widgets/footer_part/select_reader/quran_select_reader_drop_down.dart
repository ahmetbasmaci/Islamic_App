import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';

import '../../../../../../core/utils/enums/enums.dart';
import '../../../../../../core/utils/resources/resources.dart';
import '../../../../quran.dart';

class QuranSelectReaderDropDown extends StatelessWidget {
  const QuranSelectReaderDropDown({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MushafQiraatCubit, MushafQiraatState>(
      buildWhen: (prev, curr) => prev.activeRiwayah != curr.activeRiwayah,
      builder: (context, qiraatState) {
        return BlocBuilder<QuranReaderCubit, QuranReaderState>(
          builder: (context, readerState) {
            final readerCubit = context.read<QuranReaderCubit>();
            final readers = readerCubit.readersForRiwayah(qiraatState.activeRiwayah);
            final currentValue = readers.contains(readerState.selectedQuranReader)
                ? readerState.selectedQuranReader
                : readers.first;

            if (currentValue != readerState.selectedQuranReader) {
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (context.mounted) {
                  readerCubit.syncForRiwayah(qiraatState.activeRiwayah);
                }
              });
            }

            final s = AppStrings.of(context);
            final primary = context.themeColors.primary;
            return AppModernDropdown<QuranReader>(
              value: currentValue,
              preferOpenUpward: true,
              compact: true,
              leadingIcon: Icons.record_voice_over_rounded,
              menuTitle: s.quranRecitersOfRiwayah(
                qiraatState.activeProfile.localizedName(s),
              ),
              minMenuWidth: 250,
              maxMenuHeight: context.height * 0.42,
              onChanged: (newReader) => readerCubit.updateQuranReader(newReader),
              items: readers
                  .map(
                    (item) => AppModernDropdownItem<QuranReader>(
                      value: item,
                      label: item.translatedName,
                      subtitle: item.isSurahLevelAudio ? s.quranFullSurahRecitation : null,
                      leading: Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          color: primary.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.graphic_eq_rounded,
                          size: 15,
                          color: primary,
                        ),
                      ),
                      trailingAction: !item.isSurahLevelAudio
                          ? IconButton(
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
                              icon: AppIcons.info,
                              onPressed: () {
                                Navigator.of(context, rootNavigator: true).pop();
                                NavigatorHelper.pushNamed(
                                  AppRoutes.quranReaderSurahDownloadScreen,
                                  extra: item,
                                );
                              },
                            )
                          : null,
                    ),
                  )
                  .toList(),
            );
          },
        );
      },
    );
  }
}
