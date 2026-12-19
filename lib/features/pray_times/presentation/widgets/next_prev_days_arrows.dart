import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/features/pray_times/pray_times.dart';

class NextPrevDaysArrows extends StatelessWidget {
  const NextPrevDaysArrows({super.key});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;

    return BlocBuilder<PrayTimesCubit, PrayTimesState>(
      builder: (context, state) {
        final model = state.currentDayPrayDetailesModel;
        final dayName = model.dayName.translatedName;

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: 1),
          ),
          child: Row(
            children: [
              IconButton(
                tooltip: s.prayerPrevDayTooltip,
                onPressed: state.isLoading
                    ? null
                    : () => context.read<PrayTimesCubit>().updatePreviosdayPrayerTimes(),
                icon: Icon(Icons.arrow_back_ios_rounded, size: 18, color: primary),
              ),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      dayName,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: primary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${model.hijriDate} ${s.prayerHijriEra}   •   ${model.gregorianDate}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12,
                        color: context.themeColors.onBackground.withValues(alpha: 0.68),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: s.prayerNextDayTooltip,
                onPressed: state.isLoading
                    ? null
                    : () => context.read<PrayTimesCubit>().updateNextdayPrayerTimes(),
                icon: Icon(Icons.arrow_forward_ios_rounded, size: 18, color: primary),
              ),
            ],
          ),
        );
      },
    );
  }
}
