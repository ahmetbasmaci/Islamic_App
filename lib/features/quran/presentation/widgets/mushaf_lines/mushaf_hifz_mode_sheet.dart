import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

import '../../cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';
import '../../cubit/quran/quran_cubit.dart';

/// Clean modal sheet letting the user choose between all 4 Hifz & revision modes.
class MushafHifzModeSheet extends StatelessWidget {
  final int currentPage;

  const MushafHifzModeSheet({super.key, required this.currentPage});

  static Future<void> show(BuildContext context, {required int currentPage}) {
    final mushafCubit = context.read<MushafQiraatCubit>();
    final quranCubit = context.read<QuranCubit>();
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      builder: (_) => MultiBlocProvider(
        providers: [
          BlocProvider.value(value: mushafCubit),
          BlocProvider.value(value: quranCubit),
        ],
        child: MushafHifzModeSheet(currentPage: currentPage),
      ),
    );
  }

  IconData _iconFor(MemorizationMaskMode mode) {
    switch (mode) {
      case MemorizationMaskMode.off:
        return Icons.visibility_rounded;
      case MemorizationMaskMode.hideAllWords:
        return Icons.visibility_off_rounded;
      case MemorizationMaskMode.showFirstWordOnly:
        return Icons.short_text_rounded;
      case MemorizationMaskMode.hideAyahEndings:
        return Icons.segment_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final isDark = context.isDark;
    final sheetBg = AppThemes.cardSurface(context.theme.brightness);
    final hairline = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;

    return BlocBuilder<MushafQiraatCubit, MushafQiraatState>(
      builder: (context, state) {
        final cubit = context.read<MushafQiraatCubit>();

        return Container(
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: 0.35),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.psychology_alt_outlined, color: primary, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          s.quranHifzPickerTitle,
                          style: const TextStyle(
                            fontSize: 16.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      if (state.isMemorizationActive)
                        TextButton.icon(
                          onPressed: () {
                            HapticFeedback.selectionClick();
                            if (state.revealedMemorizationKeys.isEmpty) {
                              cubit.revealAllOnPage(currentPage);
                            } else {
                              cubit.hideAllMemorization();
                            }
                          },
                          icon: Icon(
                            state.revealedMemorizationKeys.isEmpty
                                ? Icons.visibility_rounded
                                : Icons.visibility_off_rounded,
                            size: 16,
                          ),
                          label: Text(
                            state.revealedMemorizationKeys.isEmpty
                                ? s.quranHifzRevealPage
                                : s.quranHifzHideAll,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...MemorizationMaskMode.values.map((mode) {
                    final selected = state.memorizationMode == mode;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          HapticFeedback.selectionClick();
                          cubit.setMemorizationMode(mode);
                          if (mode != MemorizationMaskMode.off) {
                            context.read<QuranCubit>().hideTopFooterPart();
                          }
                          Navigator.of(context).pop();
                        },
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 160),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? primary.withValues(alpha: isDark ? 0.22 : 0.1)
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: selected ? primary : hairline,
                              width: selected ? 1.5 : 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  color: selected
                                      ? primary
                                      : primary.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Icon(
                                  _iconFor(mode),
                                  size: 20,
                                  color: selected ? Colors.white : primary,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      mode.localizedLabel(s),
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w800,
                                        color: selected
                                            ? primary
                                            : context.themeColors.onBackground,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      mode.localizedDescription(s),
                                      style: TextStyle(
                                        fontSize: 11.8,
                                        height: 1.35,
                                        color: context.themeColors.onBackground
                                            .withValues(alpha: 0.68),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (selected)
                                Icon(Icons.check_circle_rounded,
                                    color: primary, size: 22),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
