import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/features/pray_times/presentation/cubit/pray_times_cubit.dart';
import '../../../../core/utils/enums/enums.dart';

class PrayTimesInfo extends StatelessWidget {
  const PrayTimesInfo({super.key});

  static const _prayers = [
    (type: PrayTimeType.fajr, icon: Icons.nights_stay_outlined),
    (type: PrayTimeType.sun, icon: Icons.wb_sunny_outlined),
    (type: PrayTimeType.duhr, icon: Icons.light_mode_outlined),
    (type: PrayTimeType.asr, icon: Icons.wb_twilight_rounded),
    (type: PrayTimeType.maghrib, icon: Icons.bedtime_outlined),
    (type: PrayTimeType.isha, icon: Icons.dark_mode_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;

    return BlocBuilder<PrayTimesCubit, PrayTimesState>(
      builder: (context, state) {
        final cubit = context.read<PrayTimesCubit>();
        final now = DateTime.now();
        final isToday = cubit.currentPageDate.year == now.year &&
            cubit.currentPageDate.month == now.month &&
            cubit.currentPageDate.day == now.day;

        return Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: border, width: 1),
          ),
          child: Column(
            children: List.generate(_prayers.length, (i) {
              final entry = _prayers[i];
              final isLast = i == _prayers.length - 1;
              final isNext = isToday && entry.type == cubit.nextPrayModel.prayTimeType;
              final time = cubit.getPrayTimeByType(entry.type);

              return Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                    decoration: BoxDecoration(
                      color: isNext ? primary.withValues(alpha: 0.1) : Colors.transparent,
                      borderRadius: BorderRadius.vertical(
                        top: i == 0 ? const Radius.circular(18) : Radius.zero,
                        bottom: isLast ? const Radius.circular(18) : Radius.zero,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: isNext
                                ? primary
                                : primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            entry.icon,
                            size: 20,
                            color: isNext ? Colors.white : primary,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Row(
                            children: [
                              Text(
                                entry.type.translatedName,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: isNext ? FontWeight.w700 : FontWeight.w600,
                                  color: isNext ? primary : context.themeColors.onBackground,
                                ),
                              ),
                              if (isNext) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: primary.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    AppStrings.of(context).prayerNextTag,
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: primary,
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        Text(
                          time,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                            color: isNext
                                ? primary
                                : context.themeColors.onBackground.withValues(alpha: 0.85),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (!isLast) Divider(height: 1, indent: 68, endIndent: 16, color: border),
                ],
              );
            }),
          ),
        );
      },
    );
  }
}
