import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import 'package:zad_almumin/features/quran/quran.dart';

import '../cubit/khatmah_cubit.dart';

class HomeKhatmahCard extends StatelessWidget {
  const HomeKhatmahCard({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<KhatmahCubit, KhatmahState>(
      builder: (context, state) {
        final s = AppStrings.of(context);
        final isDark = context.isDark;
        final primary = context.themeColors.primary;
        final secondary = context.themeColors.secondary;
        final cardColor = AppThemes.cardSurface(context.theme.brightness);
        final borderColor = AppThemes.hairlineBorder(context.theme.brightness);
        final plan = state.plan;
        final now = DateTime.now();

        if (!plan.isActive) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: AppPressableScale(
              borderRadius: BorderRadius.circular(16),
              onTap: () => NavigatorHelper.pushNamed(AppRoutes.khatmah),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: primary.withValues(alpha: 0.28),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(Icons.auto_stories_rounded, color: primary, size: 22),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.khatmahHomeCtaTitle,
                            style: const TextStyle(
                              fontSize: 13.8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.khatmahHomeCtaSubtitle,
                            style: TextStyle(
                              fontSize: 11.8,
                              color: context.themeColors.onBackground.withValues(alpha: 0.68),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward_ios_rounded, size: 15, color: primary),
                  ],
                ),
              ),
            ),
          );
        }

        final percentInt = (plan.progressPercent * 100).round();
        final remToday = plan.todayRemainingPages(now);
        final streak = plan.effectiveStreak(now);
        final isAr = context.isArabicLang;
        final pctStr = isAr ? percentInt.arabicNumber : '$percentInt';
        final remStr = isAr ? remToday.arabicNumber : '$remToday';
        final streakStr = isAr ? streak.arabicNumber : '$streak';
        final nextPageStr =
            isAr ? plan.nextPageToRead.arabicNumber : '${plan.nextPageToRead}';

        return Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Icon(Icons.auto_stories_rounded, color: primary, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.khatmahCardTitle,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (streak > 0)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: secondary.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.local_fire_department_rounded,
                              size: 13,
                              color: isDark ? secondary : const Color(0xFFB57C17),
                            ),
                            const SizedBox(width: 3),
                            Text(
                              s.khatmahStreakDays(streakStr),
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isDark ? secondary : const Color(0xFF9C6912),
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(width: 6),
                    InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () => NavigatorHelper.pushNamed(AppRoutes.khatmah),
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: Icon(
                          Icons.settings_outlined,
                          size: 18,
                          color: context.themeColors.onBackground.withValues(alpha: 0.65),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: plan.progressPercent,
                    minHeight: 8,
                    backgroundColor: primary.withValues(alpha: isDark ? 0.2 : 0.12),
                    valueColor: AlwaysStoppedAnimation<Color>(primary),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Text(
                      s.khatmahProgressPercent(pctStr),
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        remToday == 0
                            ? s.khatmahTodayDoneBadge
                            : s.khatmahRemainingToday(remStr),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.8,
                          fontWeight: FontWeight.w600,
                          color: remToday == 0
                              ? context.themeColors.success
                              : context.themeColors.onBackground.withValues(alpha: 0.72),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          context.read<QuranCubit>().goToPage(plan.nextPageToRead - 1);
                          NavigatorHelper.pushReplacementNamed(AppRoutes.quran);
                        },
                        icon: const Icon(Icons.menu_book_rounded, size: 17),
                        label: Text(s.khatmahContinueFromPage(nextPageStr)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (remToday > 0)
                      OutlinedButton(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          context.read<KhatmahCubit>().completeTodayWird();
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(
                          s.khatmahMarkTodayDone,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
