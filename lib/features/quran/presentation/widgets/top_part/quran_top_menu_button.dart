import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import '../../../quran.dart';

/// Direct bookmark-current-page button placed next to Search in the Quran top bar.
/// (Theme light/dark toggle lives exclusively in More and Settings per user preference.)
class QuranTopMenuButton extends StatelessWidget {
  const QuranTopMenuButton({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<QuranCubit, QuranState>(
      buildWhen: (prev, curr) =>
          prev.selectedPageInfo.pageNumber != curr.selectedPageInfo.pageNumber ||
          prev.markedPages != curr.markedPages,
      builder: (context, state) {
        final currentPage = state.selectedPageInfo.pageNumber;
        final isMarked = state.markedPages.any(
          (p) => p.pageNumber == currentPage && p.isMarked,
        );
        final primary = context.themeColors.primary;

        final s = AppStrings.of(context);
        return QuranAppbarButton(
          child: IconButton(
            tooltip: isMarked
                ? s.quranRemovePageBookmarkTooltip
                : s.quranAddPageBookmarkTooltip,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
              child: isMarked
                  ? Icon(
                      Icons.bookmark_rounded,
                      key: const ValueKey('page_bookmarked'),
                      color: primary,
                    )
                  : const Icon(
                      Icons.bookmark_add_outlined,
                      key: ValueKey('page_unbookmarked'),
                    ),
            ),
            onPressed: () => context.read<QuranCubit>().showAddQuranPageMarkDialog(),
          ),
        );
      },
    );
  }
}
