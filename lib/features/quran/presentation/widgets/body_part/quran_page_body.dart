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
        final markedMap = <int, BookmarkCategory>{
          for (final element in state.markedPages)
            if (element.isMarked) element.pageNumber: element.category,
        };
        final bgColor = context.themeColors.background;

        return SafeArea(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isTabletTwoPageSpread =
                    !state.showTafseerPage &&
                    constraints.maxWidth >= 760 &&
                    constraints.maxWidth > constraints.maxHeight;

                if (isTabletTwoPageSpread) {
                  final spreadCount = (quranCubit.totalPages + 1) ~/ 2;
                  return PageView.builder(
                    itemCount: spreadCount,
                    controller: PageController(
                      initialPage: (quranCubit.pageController.hasClients
                              ? (quranCubit.pageController.page?.round() ?? 0)
                              : (state.selectedPageInfo.pageNumber - 1).clamp(0, quranCubit.totalPages - 1)) ~/
                          2,
                    ),
                    physics: const PageScrollPhysics(parent: BouncingScrollPhysics()),
                    onPageChanged: (spreadIdx) {
                      final rightPageIdx = spreadIdx * 2;
                      quranCubit.onPageChanged(rightPageIdx);
                      context.read<MushafQiraatCubit>().ensurePageLoaded(rightPageIdx + 1);
                      if (rightPageIdx + 2 <= quranCubit.totalPages) {
                        context.read<MushafQiraatCubit>().ensurePageLoaded(rightPageIdx + 2);
                      }
                    },
                    itemBuilder: (context, spreadIdx) {
                      final rightPage = spreadIdx * 2 + 1;
                      final leftPage = rightPage + 1;
                      final dividerColor = context.theme.dividerColor;
                      return Row(
                        children: [
                          Expanded(
                            child: RepaintBoundary(
                              key: ValueKey('mushaf_page_$rightPage'),
                              child: _quranPageWidget(
                                markedCategory: markedMap[rightPage],
                                context: context,
                                page: rightPage,
                                showTafseerPage: false,
                                bgColor: bgColor,
                              ),
                            ),
                          ),
                          Container(
                            width: 1.5,
                            color: dividerColor.withValues(alpha: 0.7),
                          ),
                          Expanded(
                            child: leftPage <= quranCubit.totalPages
                                ? RepaintBoundary(
                                    key: ValueKey('mushaf_page_$leftPage'),
                                    child: _quranPageWidget(
                                      markedCategory: markedMap[leftPage],
                                      context: context,
                                      page: leftPage,
                                      showTafseerPage: false,
                                      bgColor: bgColor,
                                    ),
                                  )
                                : ColoredBox(color: bgColor),
                          ),
                        ],
                      );
                    },
                  );
                }

                return PageView.builder(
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
                    return RepaintBoundary(
                      key: ValueKey('mushaf_page_$page'),
                      child: _quranPageWidget(
                        markedCategory: markedMap[page],
                        context: context,
                        page: page,
                        showTafseerPage: state.showTafseerPage,
                        bgColor: bgColor,
                      ),
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _quranPageWidget({
    required BookmarkCategory? markedCategory,
    required BuildContext context,
    required int page,
    required bool showTafseerPage,
    required Color bgColor,
  }) {
    final Widget pageContent = showTafseerPage
        ? QuranPageBodyTexts(page: page)
        : Mushaf15LinePage(page: page);

    return QuranBanner(
      isMarked: markedCategory != null,
      category: markedCategory ?? BookmarkCategory.general,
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
