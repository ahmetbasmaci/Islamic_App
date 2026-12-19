import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/features/quran/quran.dart';

class QuranPageFooter extends StatelessWidget {
  const QuranPageFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranCubit, QuranState>(
      builder: (context, state) {
        final bottomInset = MediaQuery.of(context).padding.bottom;
        final footerHeight = AppSizes.downPartHeight +
            bottomInset +
            (state.isLoading ? AppSizes.loadingRowHeight : 0);

        return AnimatedPositioned(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          bottom: state.showTopFooterPart ? 0 : -(footerHeight + 16),
          left: 0,
          right: 0,
          child: Container(
            height: footerHeight,
            width: context.width,
            padding: EdgeInsets.only(bottom: bottomInset),
            decoration: AppDecorations.quranBottmCard(context),
            child: const Column(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: <Widget>[
                QuranFooterDownloadingProgressPart(),
                QuranFooterSelectReaderAndSurahParts(),
                QuranFooterButtonsPart(),
              ],
            ),
          ),
        );
      },
    );
  }
}
