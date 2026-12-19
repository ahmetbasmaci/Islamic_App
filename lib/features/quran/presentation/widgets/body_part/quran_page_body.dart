import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

import '../../../quran.dart';

class QuranPageBody extends StatelessWidget {
  const QuranPageBody({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranCubit, QuranState>(
      builder: (context, state) {
        final quranCubit = context.read<QuranCubit>();
        final markedPageNumbers = state.markedPages
            .where((element) => element.isMarked)
            .map((element) => element.pageNumber)
            .toSet();

        return SafeArea(
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: PageView.builder(
              controller: quranCubit.pageController,
              itemCount: quranCubit.totalPages,
              onPageChanged: quranCubit.onPageChanged,
              itemBuilder: (context, index) {
                final page = index + 1;
                final isMarked = markedPageNumbers.contains(page);
                return _quranPageWidget(
                  isMarked: isMarked,
                  context: context,
                  page: page,
                  state: state,
                );
              },
            ),
          ),
        );
      },
    );
  }

  QuranBanner _quranPageWidget({
    required bool isMarked,
    required BuildContext context,
    required int page,
    required QuranState state,
  }) {
    // Primary Mushaf view: Ayah-style interactive 15-line engine (Hafs & Shu'bah + Diffs).
    // Switches cleanly to Tafseer view when Tafseer mode is toggled.
    final Widget pageContent = state.showTafseerPage
        ? QuranPageBodyTexts(page: page)
        : Mushaf15LinePage(page: page);

    return QuranBanner(
      isMarked: isMarked,
      child: GestureDetector(
        onTap: () => context.read<QuranCubit>().pagePressed(),
        onLongPress: () => context.read<QuranCubit>().showAddQuranPageMarkDialog(),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          color: context.themeColors.background,
          child: pageContent,
        ),
      ),
    );
  }
}
