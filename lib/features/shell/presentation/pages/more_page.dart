import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../config/local/l10n.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/helpers/navigator_helper.dart';
import '../../../../core/utils/app_router.dart';
import '../../../../core/widget/animations/app_motion.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../../../theme/theme.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final strings = AppStrings.of(context);

    return AppScaffold(
      title: isAr ? 'المزيد' : 'More',
      usePadding: false,
      isRootTab: true,
      showSettingsBtn: false,
      actions: [
        BlocBuilder<ThemeCubit, ThemeState>(
          builder: (context, state) {
            final isDark = state.theme.brightness == Brightness.dark;
            return IconButton(
              tooltip: strings.changeTheme,
              icon: Icon(isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded),
              onPressed: () => context.read<ThemeCubit>().triggerTheme(),
            );
          },
        ),
      ],
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        children: [
          AppFadeSlideIn(
            index: 0,
            child: _MoreSectionGroup(
              title: isAr ? 'القرآن والقراءات' : 'Quran & Qira\'at',
              items: [
                _MoreMenuItem(
                  title: isAr ? 'أصول وفروقات القراءات' : 'Qira\'at Rules & Differences',
                  subtitle: isAr
                      ? 'حفص وشعبة عن عاصم — ٦٨٣ كلمة مع شرح النطق'
                      : 'Hafs & Shu\'bah comparison guide',
                  icon: Icons.compare_arrows_rounded,
                  accent: context.themeColors.primary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.qiraatGuide),
                ),
                _MoreMenuItem(
                  title: isAr ? 'تفاسير القرآن' : strings.tafsirs,
                  subtitle: isAr
                      ? 'تحميل واختيار كتب التفسير الموثوقة'
                      : 'Download and select Tafseer books',
                  icon: Icons.my_library_books_outlined,
                  accent: context.themeColors.secondary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.tafseer),
                ),
                _MoreMenuItem(
                  title: isAr ? 'إدارة تحميل التلاوات' : 'Offline Audio Downloads',
                  subtitle: isAr
                      ? 'تحميل السور للاستماع أوفلاين (حفص وشعبة) وإدارة المساحة'
                      : 'Download surahs for offline listening & manage storage',
                  icon: Icons.cloud_download_outlined,
                  accent: context.themeColors.primary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.audioDownloads),
                ),
                _MoreMenuItem(
                  title: strings.quranRevidion,
                  subtitle: isAr
                      ? 'اختبر حفظك بأوائل الصفحات والأجزاء'
                      : 'Test your memorization by page & juz',
                  icon: Icons.quiz_outlined,
                  accent: context.themeColors.third,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.quranQuestions),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppFadeSlideIn(
            index: 2,
            child: _MoreSectionGroup(
              title: isAr ? 'العبادات والمحفوظات' : 'Worship & Saved',
              items: [
                _MoreMenuItem(
                  title: isAr ? 'المسبحة الذكية' : 'Smart Tasbih',
                  subtitle: isAr
                      ? 'عداد تسبيح تفاعلي بالأذكار المأثورة والاهتزاز الهادئ'
                      : 'Interactive digital tasbih counter',
                  icon: Icons.touch_app_rounded,
                  accent: context.themeColors.primary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.tasbih),
                ),
                _MoreMenuItem(
                  title: isAr ? 'التقويم الهجري والأيام البيض' : 'Hijri Calendar',
                  subtitle: isAr
                      ? 'التاريخ الهجري، الأيام البيض (١٣-١٤-١٥)، والمناسبات الإسلامية'
                      : 'Hijri calendar, White Days & Islamic occasions',
                  icon: Icons.calendar_month_rounded,
                  accent: context.themeColors.secondary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.hijriCalendar),
                ),
                _MoreMenuItem(
                  title: isAr ? 'بوصلة القبلة' : 'Qibla Compass',
                  subtitle: isAr
                      ? 'تحديد اتجاه الكعبة المشرفة بدقة وبدون إنترنت'
                      : 'Offline Qibla direction compass',
                  icon: Icons.explore_outlined,
                  accent: context.themeColors.primary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.qibla),
                ),
                _MoreMenuItem(
                  title: strings.alarm,
                  subtitle: isAr
                      ? 'تنبيهات الأذان، أذكار الصباح والمساء، الكهف، والصيام'
                      : 'Adhan, daily Azkar, Al-Kahf & fasting alarms',
                  icon: Icons.notifications_active_outlined,
                  accent: context.themeColors.secondary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.alarm),
                ),
                _MoreMenuItem(
                  title: strings.favorite,
                  subtitle: isAr
                      ? 'الآيات والأحاديث والأذكار المحفوظة'
                      : 'Your saved ayahs, hadiths & azkar',
                  icon: Icons.favorite_border_rounded,
                  accent: context.themeColors.error,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.favorite),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppFadeSlideIn(
            index: 3,
            child: _MoreSectionGroup(
              title: isAr ? 'التطبيق والتفضيلات' : 'App & Preferences',
              items: [
                _MoreMenuItem(
                  title: strings.settings,
                  subtitle: isAr ? 'المظهر النهاري والليلي، ولغة التطبيق' : 'Appearance & language',
                  icon: Icons.tune_rounded,
                  accent: context.themeColors.primary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.settings),
                ),
                _MoreMenuItem(
                  title: isAr ? 'المراجع والمصادر' : 'Sources & References',
                  subtitle: isAr
                      ? 'مصادر المصحف، التفاسير، الروايات، والقراء'
                      : 'Quran, Tafseer, Qira\'at & reciters sources',
                  icon: Icons.verified_outlined,
                  accent: context.themeColors.secondary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.sources),
                ),
                _MoreMenuItem(
                  title: isAr ? 'فريق دعم زاد المؤمن' : 'Zad Al-Mumin Support',
                  subtitle: isAr
                      ? 'تواصل معنا لاستفسارك أو للإبلاغ عن أي خطأ'
                      : 'Contact support or report an issue',
                  icon: Icons.support_agent_rounded,
                  accent: context.themeColors.third,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.appDeveloper),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MoreSectionGroup extends StatelessWidget {
  const _MoreSectionGroup({
    required this.title,
    required this.items,
  });

  final String title;
  final List<_MoreMenuItem> items;

  @override
  Widget build(BuildContext context) {
    final surface = AppThemes.cardSurface(context.theme.brightness);
    final border = AppThemes.hairlineBorder(context.theme.brightness);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 6, bottom: 8),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: context.themeColors.primary,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: border, width: 1),
          ),
          child: Column(
            children: List.generate(items.length, (i) {
              final item = items[i];
              final isLast = i == items.length - 1;
              return Column(
                children: [
                  AppPressableScale(
                    borderRadius: BorderRadius.vertical(
                      top: i == 0 ? const Radius.circular(16) : Radius.zero,
                      bottom: isLast ? const Radius.circular(16) : Radius.zero,
                    ),
                    onTap: item.onTap,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: item.accent.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(11),
                            ),
                            child: Icon(item.icon, color: item.accent, size: 21),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.title,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: context.themeColors.onBackground,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.subtitle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: context.themeColors.onBackground.withValues(alpha: 0.62),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 15,
                            color: context.themeColors.onBackground.withValues(alpha: 0.4),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!isLast)
                    Divider(
                      height: 1,
                      indent: 66,
                      endIndent: 14,
                      color: border,
                    ),
                ],
              );
            }),
          ),
        ),
      ],
    );
  }
}

class _MoreMenuItem {
  const _MoreMenuItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;
}
