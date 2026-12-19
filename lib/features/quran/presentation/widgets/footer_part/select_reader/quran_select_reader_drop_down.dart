import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';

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
                child: DropdownButton<QuranReader>(
                  isExpanded: true,
                  isDense: true,
                  value: currentValue,
                  menuMaxHeight: context.height * .35,
                  onChanged: (newReader) {
                    if (newReader != null) {
                      readerCubit.updateQuranReader(newReader);
                    }
                  },
                  selectedItemBuilder: (context) => readers
                      .map(
                        (item) => Align(
                          alignment: AlignmentDirectional.centerStart,
                          child: Text(
                            item.translatedName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppStyles.bodyMediumBold(context).copyWith(fontSize: 13),
                          ),
                        ),
                      )
                      .toList(),
                  items: readers
                      .map(
                        (item) => DropdownMenuItem<QuranReader>(
                          value: item,
                          child: _dropDownItem(context, item, currentValue),
                        ),
                      )
                      .toList(),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _dropDownItem(BuildContext context, QuranReader item, QuranReader selected) {
    return Row(
      children: [
        Expanded(child: _title(context, item, selected)),
        if (!item.isSurahLevelAudio) infoButton(context, item),
      ],
    );
  }

  Widget _title(BuildContext context, QuranReader item, QuranReader selected) {
    return Text(
      item.translatedName,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: selected == item ? AppStyles.bodyMediumBold(context) : AppStyles.bodyMedium(context),
    );
  }

  Widget infoButton(BuildContext context, QuranReader item) {
    return IconButton(
      icon: AppIcons.info,
      onPressed: () {
        NavigatorHelper.pushNamed(AppRoutes.quranReaderSurahDownloadScreen, extra: item);
      },
    );
  }
}
