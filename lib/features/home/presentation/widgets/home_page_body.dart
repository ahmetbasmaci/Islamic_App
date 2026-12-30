import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import 'package:zad_almumin/features/khatmah/presentation/widgets/home_khatmah_card.dart';
import 'package:zad_almumin/features/pray_times/presentation/cubit/pray_times_cubit.dart';
import '../../../../core/extentions/extentions.dart';
import 'hadith_part/app_card_content_hadith.dart';
import 'quran_part/app_card_content_quran.dart';

class HomePageBody extends StatelessWidget {
  const HomePageBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const SingleChildScrollView(
      padding: EdgeInsets.only(top: 12, bottom: 28),
      physics: BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
      child: Column(
        children: [
          AppFadeSlideIn(index: 0, child: _DailyPrayerBanner()),
          SizedBox(height: 12),
          AppFadeSlideIn(index: 1, child: _HomeQuickAccessStrip()),
          SizedBox(height: 10),
          AppFadeSlideIn(index: 2, child: HomeKhatmahCard()),
          AppFadeSlideIn(index: 3, child: AppCardContentQuran()),
          AppFadeSlideIn(index: 4, child: AppCardContentHadith()),
        ],
      ),
    );
  }
}

class _DailyPrayerBanner extends StatelessWidget {
  const _DailyPrayerBanner();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final isDark = context.isDark;
    final primary = context.themeColors.primary;
    final secondary = context.themeColors.secondary;

    return BlocBuilder<PrayTimesCubit, PrayTimesState>(
      builder: (context, state) {
        final cubit = context.read<PrayTimesCubit>();
        final nextPrayerName = cubit.nextPrayModel.prayTimeType.translatedName;
        final hijriDate = state.currentDayPrayDetailesModel.hijriDate;
        final dayName = state.currentDayPrayDetailesModel.dayName.translatedName;

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: AppPressableScale(
            borderRadius: BorderRadius.circular(18),
            onTap: () => NavigatorHelper.pushReplacementNamed(AppRoutes.prayTimes),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                gradient: AppThemes.heroGradient(context.theme.brightness, primary),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: secondary.withValues(alpha: 0.35), width: 1),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.wb_twilight_rounded,
                              size: 16,
                              color: isDark ? secondary : const Color(0xFFF3DFA8),
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                strings.appHomeNextPrayer(nextPrayerName),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white.withValues(alpha: 0.9),
                                ),
                              ),
                            ),
                            if (cubit.selectedManualCity != null) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.location_city_rounded,
                                      size: 11,
                                      color: Colors.white,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      cubit.selectedManualCity!.localizedName(context.localeCode),
                                      style: const TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          state.isLoading
                              ? '...'
                              : (state.timeLeftToNextPrayTime.isEmpty
                                  ? '--:--:--'
                                  : state.timeLeftToNextPrayTime),
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.1,
                            color: Colors.white,
                          ),
                        ),
                        if (hijriDate.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            strings.appHomeHijriBanner(dayName, hijriDate),
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.white.withValues(alpha: 0.74),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 17,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _HomeQuickAccessStrip extends StatelessWidget {
  const _HomeQuickAccessStrip();

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);
    final shortcuts = [
      (
        label: strings.appHomeQuickQiraat,
        icon: Icons.compare_arrows_rounded,
        route: AppRoutes.qiraatGuide,
        accent: context.themeColors.primary,
      ),
      (
        label: strings.appHomeQuickRevision,
        icon: Icons.quiz_outlined,
        route: AppRoutes.quranQuestions,
        accent: context.themeColors.secondary,
      ),
      (
        label: strings.appHomeQuickAlarms,
        icon: Icons.notifications_active_outlined,
        route: AppRoutes.alarm,
        accent: context.themeColors.third,
      ),
      (
        label: strings.favorite,
        icon: Icons.favorite_border_rounded,
        route: AppRoutes.favorite,
        accent: context.themeColors.error,
      ),
    ];

    final cardColor = AppThemes.cardSurface(context.theme.brightness);
    final borderColor = AppThemes.hairlineBorder(context.theme.brightness);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: shortcuts.map((item) {
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: AppPressableScale(
                borderRadius: BorderRadius.circular(14),
                onTap: () => NavigatorHelper.pushNamed(item.route),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
                  decoration: BoxDecoration(
                    color: cardColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: borderColor, width: 1),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: item.accent.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(item.icon, color: item.accent, size: 20),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: context.themeColors.onBackground,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
