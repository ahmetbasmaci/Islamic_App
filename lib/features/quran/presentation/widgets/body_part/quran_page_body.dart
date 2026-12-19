import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

import '../../../quran.dart';

class QuranPageBody extends StatelessWidget {
  const QuranPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranCubit, QuranState>(
      buildWhen: (prev, curr) =>
          prev.showTafseerPage != curr.showTafseerPage ||
          prev.markedPages != curr.markedPages,
      builder: (context, state) {
        final quranCubit = context.read<QuranCubit>();
        final markedPageNumbers = state.markedPages
            .where((element) => element.isMarked)
            .map((element) => element.pageNumber)
            .toSet();
        final bgColor = context.themeColors.background;

        return SafeArea(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: PageView.builder(
              controller: quranCubit.pageController,
              itemCount: quranCubit.totalPages,
              allowImplicitScrolling: true,
              physics: const PageScrollPhysics(parent: BouncingScrollPhysics()),
              onPageChanged: (index) {
                quranCubit.onPageChanged(index);
                context.read<MushafQiraatCubit>().ensurePageLoaded(index + 1);
              },
              itemBuilder: (context, index) {
                final page = index + 1;
                final isMarked = markedPageNumbers.contains(page);
                return RepaintBoundary(
                  key: ValueKey('mushaf_page_$page'),
                  child: _quranPageWidget(
                    isMarked: isMarked,
                    context: context,
                    page: page,
                    showTafseerPage: state.showTafseerPage,
                    bgColor: bgColor,
                  ),
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _quranPageWidget({
    required bool isMarked,
    required BuildContext context,
    required int page,
    required bool showTafseerPage,
    required Color bgColor,
  }) {
    final Widget pageContent = showTafseerPage
        ? QuranPageBodyTexts(page: page)
        : Mushaf15LinePage(page: page);

    return QuranBanner(
      isMarked: isMarked,
      child: GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () => context.read<QuranCubit>().pagePressed(),
        onLongPress: () => context.read<QuranCubit>().showAddQuranPageMarkDialog(),
        child: ColoredBox(
          color: bgColor,
          child: pageContent,
        ),
      ),
    );
  }
}
