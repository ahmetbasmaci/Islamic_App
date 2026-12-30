import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/helpers/toats_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/features/khatmah/presentation/cubit/khatmah_cubit.dart';

import '../../cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';
import '../../cubit/quran/quran_cubit.dart';
import 'mushaf_hifz_mode_sheet.dart';
import 'mushaf_page_diffs_sheet.dart';
import 'mushaf_riwayah_picker_sheet.dart';
import 'mushaf_tajweed_legend_sheet.dart';

class MushafQiraahToolbar extends StatelessWidget {
  final int currentPage;

  const MushafQiraahToolbar({super.key, required this.currentPage});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<MushafQiraatCubit, MushafQiraatState>(
      builder: (context, state) {
        final s = AppStrings.of(context);
        final cubit = context.read<MushafQiraatCubit>();
        final primary = context.themeColors.primary;
        final isDark = context.isDark;
        final diffAccent = isDark ? const Color(0xFFE07A7A) : const Color(0xFF9E2A2B);
        final pageLayout = state.loadedPages[currentPage];
        final pageDiffCount = pageLayout == null
            ? 0
            : pageLayout.diffCountForPair(state.activeRiwayah, state.compareRiwayah);
        final currentSurahNumber = context.read<QuranCubit>().state.selectedPageInfo.surahNumber;
        final activeShort = state.activeProfile.localizedShortLabel(s);
        final counterpartShort = state.counterpartProfile.localizedShortLabel(s);
        final diffCountStr = context.isArabicLang
            ? pageDiffCount.arabicNumber
            : '$pageDiffCount';

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _riwayahPairPill(
                  context: context,
                  activeShort: activeShort,
                  compareShort: counterpartShort,
                  primary: primary,
                  isDark: isDark,
                ),
                const SizedBox(width: 8),
                _khatmahQuickMarkChip(context, primary),
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  selected: state.isMemorizationActive,
                  selectedColor: primary.withValues(alpha: 0.16),
                  checkmarkColor: primary,
                  avatar: state.isMemorizationActive
                      ? null
                      : Icon(Icons.visibility_off_outlined, size: 15, color: primary),
                  side: BorderSide(
                    color: state.isMemorizationActive
                        ? primary.withValues(alpha: 0.55)
                        : context.theme.dividerColor,
                  ),
                  label: Text(
                    state.memorizationMode.localizedLabel(s),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: state.isMemorizationActive
                          ? primary
                          : context.themeColors.onBackground,
                    ),
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    MushafHifzModeSheet.show(context, currentPage: currentPage);
                  },
                ),
                if (state.isMemorizationActive) ...[
                  const SizedBox(width: 6),
                  ActionChip(
                    visualDensity: VisualDensity.compact,
                    avatar: Icon(
                      state.revealedMemorizationKeys.isEmpty
                          ? Icons.visibility_rounded
                          : Icons.visibility_off_rounded,
                      size: 15,
                      color: primary,
                    ),
                    label: Text(
                      state.revealedMemorizationKeys.isEmpty
                          ? s.quranHifzRevealPage
                          : s.quranHifzHideAll,
                      style: const TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700),
                    ),
                    onPressed: () {
                      HapticFeedback.selectionClick();
                      if (state.revealedMemorizationKeys.isEmpty) {
                        cubit.revealAllOnPage(currentPage);
                      } else {
                        cubit.hideAllMemorization();
                      }
                    },
                  ),
                ],
                const SizedBox(width: 8),
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  selected: state.showDiffsWithCounterpart,
                  selectedColor: diffAccent.withValues(alpha: 0.14),
                  checkmarkColor: diffAccent,
                  side: BorderSide(
                    color: state.showDiffsWithCounterpart
                        ? diffAccent.withValues(alpha: 0.55)
                        : context.theme.dividerColor,
                  ),
                  label: Text(
                    s.quranRiwayahDiffsChip(counterpartShort),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: state.showDiffsWithCounterpart
                          ? diffAccent
                          : context.themeColors.onBackground,
                    ),
                  ),
                  onSelected: (_) => cubit.toggleShowDiffs(),
                ),
                const SizedBox(width: 8),
                FilterChip(
                  visualDensity: VisualDensity.compact,
                  selected: state.showTajweedColors,
                  selectedColor: primary.withValues(alpha: 0.16),
                  checkmarkColor: primary,
                  avatar: state.showTajweedColors
                      ? null
                      : Icon(Icons.palette_outlined, size: 15, color: primary),
                  side: BorderSide(
                    color: state.showTajweedColors
                        ? primary.withValues(alpha: 0.55)
                        : context.theme.dividerColor,
                  ),
                  label: Text(
                    s.tajweedColorsChipLabel,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: state.showTajweedColors
                          ? primary
                          : context.themeColors.onBackground,
                    ),
                  ),
                  onSelected: (_) {
                    HapticFeedback.selectionClick();
                    cubit.toggleShowTajweedColors();
                  },
                ),
                const SizedBox(width: 4),
                IconButton(
                  tooltip: s.tajweedLegendTitle,
                  visualDensity: VisualDensity.compact,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                  icon: Icon(Icons.help_outline_rounded, size: 18, color: primary),
                  onPressed: () => MushafTajweedLegendSheet.show(context),
                ),
                const SizedBox(width: 6),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: Icon(
                    Icons.compare_arrows_rounded,
                    size: 16,
                    color: pageDiffCount > 0 ? diffAccent : primary,
                  ),
                  label: Text(
                    pageDiffCount > 0
                        ? s.quranPageDiffsCount(diffCountStr)
                        : s.quranPageDiffsLabel,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  onPressed: () => MushafPageDiffsSheet.show(context, currentPage),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: state.paperTheme.swatchPreviewColor(),
                      border: Border.all(color: Colors.grey.withValues(alpha: 0.7)),
                    ),
                  ),
                  label: Text(
                    state.paperTheme.localizedLabel(s),
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  onPressed: () => MushafRiwayahPickerSheet.show(context),
                ),
                const SizedBox(width: 8),
                ActionChip(
                  visualDensity: VisualDensity.compact,
                  avatar: Icon(Icons.menu_book_outlined, size: 16, color: primary),
                  label: Text(
                    s.quranQiraatGuideChip,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                  onPressed: () async {
                    final quranCubit = context.read<QuranCubit>();
                    await NavigatorHelper.pushNamed(
                      AppRoutes.qiraatGuide,
                      extra: {
                        'surahNumber': currentSurahNumber > 0 ? currentSurahNumber : 2,
                        'tabIndex': 0,
                      },
                    );
                    quranCubit.hideTopFooterPart();
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _riwayahPairPill({
    required BuildContext context,
    required String activeShort,
    required String compareShort,
    required Color primary,
    required bool isDark,
  }) {
    return Material(
      color: primary,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          MushafRiwayahPickerSheet.show(context);
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                activeShort,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 5),
              Icon(
                Icons.compare_arrows_rounded,
                size: 14,
                color: Colors.white.withValues(alpha: 0.9),
              ),
              const SizedBox(width: 5),
              Text(
                compareShort,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(width: 3),
              const Icon(Icons.keyboard_arrow_down_rounded, size: 15, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }

  Widget _khatmahQuickMarkChip(BuildContext context, Color primary) {
    KhatmahCubit? khatmahCubit;
    try {
      khatmahCubit = context.read<KhatmahCubit>();
    } catch (_) {
      return const SizedBox.shrink();
    }
    return BlocBuilder<KhatmahCubit, KhatmahState>(
      bloc: khatmahCubit,
      builder: (context, kState) {
        if (!kState.plan.isActive) return const SizedBox.shrink();
        final s = AppStrings.of(context);
        final alreadyMarked = kState.plan.lastCompletedPage >= currentPage;
        return Padding(
          padding: const EdgeInsetsDirectional.only(end: 8),
          child: ActionChip(
            visualDensity: VisualDensity.compact,
            avatar: Icon(
              alreadyMarked ? Icons.check_circle_rounded : Icons.bookmark_add_outlined,
              size: 15,
              color: alreadyMarked ? context.themeColors.success : primary,
            ),
            label: Text(
              alreadyMarked ? s.khatmahPageLoggedShort : s.khatmahLogHereShort,
              style: const TextStyle(fontSize: 11.8, fontWeight: FontWeight.w700),
            ),
            onPressed: () {
              HapticFeedback.lightImpact();
              khatmahCubit!.markPageCompleted(currentPage);
              final pageStr = context.isArabicLang
                  ? currentPage.arabicNumber
                  : '$currentPage';
              ToatsHelper.showSuccess(s.khatmahProgressSavedToast(pageStr));
            },
          ),
        );
      },
    );
  }
}
