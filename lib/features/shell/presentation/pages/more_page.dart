import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../config/local/l10n.dart';
import '../../../../config/theme/app_themes.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/helpers/navigator_helper.dart';
import '../../../../core/utils/app_router.dart';
import '../../../../core/widget/animations/app_motion.dart';
import '../../../../core/widget/app_scaffold.dart';
import '../../../../src/injection_container.dart';
import '../../../theme/theme.dart';

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  @override
  Widget build(BuildContext context) {
    final strings = AppStrings.of(context);

    return AppScaffold(
      title: strings.appMore,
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
              title: strings.appMoreSectionQuran,
              items: [
                _MoreMenuItem(
                  title: strings.khatmahPageTitle,
                  subtitle: strings.khatmahHomeCtaSubtitle,
                  icon: Icons.auto_stories_rounded,
                  accent: context.themeColors.secondary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.khatmah),
                ),
                _MoreMenuItem(
                  title: strings.tadabburTitle,
                  subtitle: strings.tadabburSubtitle,
                  icon: Icons.edit_note_rounded,
                  accent: context.themeColors.primary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.tadabbur),
                ),
                _MoreMenuItem(
                  title: strings.mutashabihatTitle,
                  subtitle: strings.mutashabihatSubtitle,
                  icon: Icons.difference_outlined,
                  accent: context.themeColors.third,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.mutashabihat),
                ),
                _MoreMenuItem(
                  title: strings.qiraatGuideTitle,
                  subtitle: strings.appMoreQiraatSubtitle,
                  icon: Icons.compare_arrows_rounded,
                  accent: context.themeColors.primary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.qiraatGuide),
                ),
                _MoreMenuItem(
                  title: strings.appMoreTafseersTitle,
                  subtitle: strings.appMoreTafseersSubtitle,
                  icon: Icons.my_library_books_outlined,
                  accent: context.themeColors.secondary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.tafseer),
                ),
                _MoreMenuItem(
                  title: strings.appMoreAudioDownloadsTitle,
                  subtitle: strings.appMoreAudioDownloadsSubtitle,
                  icon: Icons.cloud_download_outlined,
                  accent: context.themeColors.primary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.audioDownloads),
                ),
                _MoreMenuItem(
                  title: strings.quranRevidion,
                  subtitle: strings.appMoreQuranRevisionSubtitle,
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
              title: strings.appMoreSectionWorship,
              items: [
                _MoreMenuItem(
                  title: strings.appMoreTasbihTitle,
                  subtitle: strings.appMoreTasbihSubtitle,
                  icon: Icons.touch_app_rounded,
                  accent: context.themeColors.primary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.tasbih),
                ),
                _MoreMenuItem(
                  title: strings.appMoreHijriTitle,
                  subtitle: strings.appMoreHijriSubtitle,
                  icon: Icons.calendar_month_rounded,
                  accent: context.themeColors.secondary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.hijriCalendar),
                ),
                _MoreMenuItem(
                  title: strings.appMoreQiblaTitle,
                  subtitle: strings.appMoreQiblaSubtitle,
                  icon: Icons.explore_outlined,
                  accent: context.themeColors.primary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.qibla),
                ),
                _MoreMenuItem(
                  title: strings.alarm,
                  subtitle: strings.appMoreAlarmSubtitle,
                  icon: Icons.notifications_active_outlined,
                  accent: context.themeColors.secondary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.alarm),
                ),
                _MoreMenuItem(
                  title: strings.favorite,
                  subtitle: strings.appMoreFavoriteSubtitle,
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
              title: strings.appMoreSectionPreferences,
              items: [
                _MoreMenuItem(
                  title: strings.settings,
                  subtitle: strings.appMoreSettingsSubtitle,
                  icon: Icons.tune_rounded,
                  accent: context.themeColors.primary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.settings),
                ),
                _MoreMenuItem(
                  title: strings.appSourcesTitle,
                  subtitle: strings.appMoreSourcesSubtitle,
                  icon: Icons.verified_outlined,
                  accent: context.themeColors.secondary,
                  onTap: () => NavigatorHelper.pushNamed(AppRoutes.sources),
                ),
                _MoreMenuItem(
                  title: strings.rateAppTitle,
                  subtitle: strings.rateAppSubtitle,
                  icon: Icons.star_rate_rounded,
                  accent: context.themeColors.secondary,
                  onTap: () => GetItManager.instance.appReviewService.openStoreListing(),
                ),
                _MoreMenuItem(
                  title: strings.appSupportTitle,
                  subtitle: strings.appMoreSupportSubtitle,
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
