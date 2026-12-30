import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

import '../../../domain/entities/qiraah_riwayah.dart';
import '../../../domain/services/tajweed_colorizer.dart';
import '../../cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';

/// Interactive modal bottom sheet displaying all 6 dynamic Tajweed color rules
/// with live KFGQPC sample words and an inline enable/disable switch.
class MushafTajweedLegendSheet extends StatelessWidget {
  const MushafTajweedLegendSheet({super.key});

  static Future<void> show(BuildContext context) {
    final mushafCubit = context.read<MushafQiraatCubit>();
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => BlocProvider.value(
        value: mushafCubit,
        child: const MushafTajweedLegendSheet(),
      ),
    );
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
        final activeFont = state.activeProfile.fontFamily;
        final inkColor = isDark ? const Color(0xFFF4F0E4) : const Color(0xFF141414);

        return Container(
          constraints: BoxConstraints(maxHeight: context.height * 0.84),
          decoration: BoxDecoration(
            color: sheetBg,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.35),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 8, 4),
                  child: Row(
                    children: [
                      Icon(Icons.palette_outlined, color: primary, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.tajweedLegendTitle,
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              s.tajweedLegendSubtitle,
                              style: TextStyle(
                                fontSize: 11.5,
                                color: context.themeColors.onBackground.withValues(alpha: 0.62),
                              ),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded),
                        onPressed: () => Navigator.of(context).pop(),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                  child: Container(
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: isDark ? 0.14 : 0.06),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: primary.withValues(alpha: 0.25)),
                    ),
                    child: SwitchListTile(
                      value: state.showTajweedColors,
                      onChanged: (_) {
                        HapticFeedback.selectionClick();
                        context.read<MushafQiraatCubit>().toggleShowTajweedColors();
                      },
                      title: Text(
                        s.tajweedColorsToggleTitle,
                        style: const TextStyle(
                          fontSize: 13.8,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        state.activeProfile.localizedName(s),
                        style: TextStyle(
                          fontSize: 11.5,
                          color: primary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 6, 16, 20),
                    itemCount: TajweedRule.values.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, idx) {
                      final rule = TajweedRule.values[idx];
                      final color = rule.color(isDark: isDark);
                      final sampleStyle = TextStyle(
                        fontFamily: activeFont.isNotEmpty
                            ? activeFont
                            : RiwayahCatalog.hafsFontFamily,
                        fontSize: 22,
                        color: inkColor,
                        height: 1.5,
                      );

                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: isDark ? 0.12 : 0.05),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: hairline),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 14,
                              height: 36,
                              decoration: BoxDecoration(
                                color: color,
                                borderRadius: BorderRadius.circular(8),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    rule.localizedTitle(s),
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: color,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    rule.localizedDescription(s),
                                    style: TextStyle(
                                      fontSize: 11.8,
                                      height: 1.4,
                                      color: context.themeColors.onBackground
                                          .withValues(alpha: 0.78),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text.rich(
                              TajweedColorizer.buildWordSpan(
                                wordText: rule.exampleWord,
                                baseStyle: sampleStyle,
                                isDark: isDark,
                              ),
                              textDirection: TextDirection.rtl,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
