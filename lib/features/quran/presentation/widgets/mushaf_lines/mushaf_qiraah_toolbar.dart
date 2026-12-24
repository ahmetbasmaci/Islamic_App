import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';

import '../../../domain/entities/qiraah_riwayah.dart';
import '../../cubit/audio/quran_audio_btn_cubit.dart';
import '../../cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';
import '../../cubit/quran/quran_cubit.dart';
import '../../cubit/quran_reader/quran_reader_cubit.dart';
import 'mushaf_page_diffs_sheet.dart';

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
        final pageDiffCount = state.loadedPages[currentPage]?.diffWordsCount ?? 0;
        final currentSurahNumber = context.read<QuranCubit>().state.selectedPageInfo.surahNumber;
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
                _riwayahSegmentedToggle(context, state, cubit, primary, isDark),
                const SizedBox(width: 8),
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
                    state.isMemorizationActive
                        ? s.quranHifzModeHideAllWords
                        : s.quranHifzModeOff,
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
                    cubit.cycleMemorizationMode();
                    if (cubit.state.isMemorizationActive) {
                      context.read<QuranCubit>().hideTopFooterPart();
                    }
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

  Widget _riwayahSegmentedToggle(
    BuildContext context,
    MushafQiraatState state,
    MushafQiraatCubit cubit,
    Color primary,
    bool isDark,
  ) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.08) : Colors.black.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: RiwayahCatalog.all.map((profile) {
          final isSelected = state.activeRiwayah == profile.riwayah;
          return GestureDetector(
            onTap: () {
              cubit.selectRiwayah(profile.riwayah);
              context.read<QuranReaderCubit>().syncForRiwayah(profile.riwayah);
              context.read<QuranAudioButtonCubit>().stop();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: isSelected ? primary : Colors.transparent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Text(
                profile.localizedName(AppStrings.of(context)),
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : context.themeColors.onBackground,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
