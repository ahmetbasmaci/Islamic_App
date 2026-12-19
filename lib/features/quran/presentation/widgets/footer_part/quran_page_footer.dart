import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/utils/resources/resources.dart';
import 'package:zad_almumin/features/quran/quran.dart';
import 'package:zad_almumin/features/shell/presentation/pages/main_shell_page.dart';

class QuranPageFooter extends StatelessWidget {
  const QuranPageFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranCubit, QuranState>(
      buildWhen: (prev, curr) =>
          prev.showTopFooterPart != curr.showTopFooterPart ||
          prev.isLoading != curr.isLoading,
      builder: (context, state) {
        final bottomInset = MediaQuery.of(context).padding.bottom;
        final navBarTotalHeight = MainShellPage.navBarHeight + bottomInset;
        final footerHeight = AppSizes.downPartHeight +
            (state.isLoading ? AppSizes.loadingRowHeight : 0);

        return AnimatedPositioned(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutCubic,
          bottom: state.showTopFooterPart ? navBarTotalHeight : -(footerHeight + 20),
          left: 0,
          right: 0,
          child: Container(
            height: footerHeight,
            width: context.width,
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
