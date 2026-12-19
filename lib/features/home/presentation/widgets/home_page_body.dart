import 'package:flutter/material.dart';
import 'package:flutter_staggered_animations/flutter_staggered_animations.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/helpers/navigator_helper.dart';
import 'package:zad_almumin/core/utils/app_router.dart';
import '../../../../core/extentions/extentions.dart';
import '../../../../core/widget/animations/animated_list_item_down_to_up.dart';
import 'hadith_part/app_card_content_hadith.dart';
import 'quran_part/app_card_content_quran.dart';
import 'zikr_part/home_page_zikr_slider_all_azkars.dart';
import 'zikr_part/home_page_zikr_slider_allah_names.dart';

class HomePageBody extends StatelessWidget {
  const HomePageBody({super.key});

  @override
  Widget build(BuildContext context) {
    return const SafeArea(
      top: false,
      child: AnimationLimiter(
        child: SingleChildScrollView(
          padding: EdgeInsets.only(top: 12, bottom: 28),
          physics: BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          child: Column(
            children: [
              AnimatedListItemDownToUp(index: 0, child: _HomeQuickAccessStrip()),
              SizedBox(height: 8),
              AnimatedListItemDownToUp(index: 1, child: AppCardContentQuran()),
              AnimatedListItemDownToUp(index: 2, child: AppCardContentHadith()),
              AnimatedListItemDownToUp(index: 3, child: HomePageZikrSliderAllAzkars()),
              AnimatedListItemDownToUp(index: 4, child: HomePageZikrSliderAllahNames()),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeQuickAccessStrip extends StatelessWidget {
  const _HomeQuickAccessStrip();

  @override
  Widget build(BuildContext context) {
    final shortcuts = [
      (
        label: 'المصحف',
        icon: Icons.menu_book_rounded,
        route: AppRoutes.quran,
        replace: true,
      ),
      (
        label: 'أصول القراءات',
        icon: Icons.compare_arrows_rounded,
        route: AppRoutes.qiraatGuide,
        replace: false,
      ),
      (
        label: 'المواقيت',
        icon: Icons.schedule_rounded,
        route: AppRoutes.prayTimes,
        replace: false,
      ),
      (
        label: 'اختبار الحفظ',
        icon: Icons.quiz_outlined,
        route: AppRoutes.quranQuestions,
        replace: false,
      ),
    ];

    final cardColor = AppThemes.cardSurface(context.theme.brightness);
    final borderColor = AppThemes.hairlineBorder(context.theme.brightness);
    final primary = context.themeColors.primary;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: shortcuts.map((item) {
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () {
                  if (item.replace) {
                    NavigatorHelper.pushReplacementNamed(item.route);
                  } else {
                    NavigatorHelper.pushNamed(item.route);
                  }
                },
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
                      Icon(item.icon, color: primary, size: 22),
                      const SizedBox(height: 6),
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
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
