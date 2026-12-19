import 'package:flutter/material.dart';
import 'package:zad_almumin/core/extentions/extentions.dart';

/// Unified icon set for the whole app.
///
/// Every icon uses the Material *Rounded* family (outlined-rounded for idle
/// states, filled-rounded for active states) so the visual language stays
/// consistent across screens.
class AppIcons {
  AppIcons._();

  // Navigation & general
  static const Icon menu = Icon(Icons.menu_rounded);
  static const Icon home = Icon(Icons.home_rounded);
  static const Icon search = Icon(Icons.search_rounded);
  static const Icon drawer = Icon(Icons.menu_rounded);
  static const Icon refresh = Icon(Icons.refresh_rounded);
  static const Icon backArrow = Icon(Icons.arrow_back_rounded);
  static const Icon leftArrow = Icon(Icons.chevron_left_rounded);
  static const Icon rightArrow = Icon(Icons.chevron_right_rounded);
  static const Icon downArrow = Icon(Icons.keyboard_arrow_down_rounded);
  static const Icon optinosVertical = Icon(Icons.more_vert_rounded);
  static const Icon optinos = Icon(Icons.more_horiz_rounded);
  static const Icon close = Icon(Icons.close_rounded);
  static const Icon info = Icon(Icons.info_outline_rounded);
  static const Icon warning = Icon(Icons.warning_amber_rounded);
  static const Icon plus = Icon(Icons.add_rounded);
  static const Icon minus = Icon(Icons.remove_rounded);
  static const Icon selectAll = Icon(Icons.select_all_rounded);

  // Actions
  static const Icon copy = Icon(Icons.copy_rounded);
  static const Icon copyFilled = Icon(Icons.check_rounded);
  static const Icon share = Icon(Icons.ios_share_rounded);
  static const Icon person = Icon(Icons.person_outline_rounded);
  static const Icon shop = Icon(Icons.storefront_rounded);
  static const Icon downlaod = Icon(Icons.download_rounded);
  static const Icon downlaodDone = Icon(Icons.download_done_rounded);

  // Settings & appearance
  static const Icon settings = Icon(Icons.tune_rounded);
  static const Icon recitationSettings = Icon(Icons.graphic_eq_rounded);
  static const Icon darkMode = Icon(Icons.dark_mode_rounded);
  static const Icon lightMode = Icon(Icons.light_mode_rounded);
  static const Icon language = Icon(Icons.translate_rounded);
  static const Icon letter = Icon(Icons.text_fields_rounded);
  static const Icon letterSize = Icon(Icons.format_size_rounded);

  // Alarms & notifications
  static const Icon alarmOn = Icon(Icons.alarm_rounded);
  static const Icon alarmOff = Icon(Icons.alarm_off_rounded);
  static const Icon notification = Icon(Icons.notifications_none_rounded);
  static const Icon prayersTime = Icon(Icons.access_time_rounded);

  // Quran & content
  static const Icon ayahsTest = Icon(Icons.quiz_outlined);
  static const Icon book = Icon(Icons.bookmarks_outlined);
  static const Icon tafseer = Icon(Icons.auto_stories_outlined);
  static const Icon quran = Icon(Icons.menu_book_rounded);
  static const Icon quranText = Icon(Icons.menu_book_rounded);
  static const Icon quranImages = Icon(Icons.image_outlined);
  static const Icon review = Icon(Icons.rate_review_outlined);
  static const Icon azkar = Icon(Icons.spa_outlined);

  // Bookmarks & favorites
  static const Icon addBookMark = Icon(Icons.bookmark_add_outlined);
  static const Icon bookmarkAdd = Icon(Icons.bookmark_add_outlined);
  static const Icon bookmarkAdded = Icon(Icons.bookmark_added_rounded);
  static const Icon favorite = Icon(Icons.favorite_border_rounded);
  static const Icon favoriteFilled = Icon(Icons.favorite_rounded);

  // Audio
  static const Icon audioPlay = Icon(Icons.play_arrow_rounded);
  static const Icon audioPause = Icon(Icons.pause_rounded);
  static const Icon stop = Icon(Icons.stop_rounded);
  static const Icon stopFilled = Icon(Icons.stop_rounded);

  static Widget animatedQuranTafseerView(bool isTafseer) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
      child: isTafseer
          ? const Icon(Icons.menu_book_rounded, key: ValueKey('quran_view'))
          : const Icon(Icons.auto_stories_outlined, key: ValueKey('tafseer_view')),
    );
  }

  static Widget animatedLightDark(BuildContext context) {
    final isLight = context.theme.brightness == Brightness.light;
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      transitionBuilder: (child, anim) => RotationTransition(turns: anim, child: child),
      child: isLight
          ? const Icon(Icons.light_mode_rounded, key: ValueKey('light'))
          : const Icon(Icons.dark_mode_rounded, key: ValueKey('dark')),
    );
  }

  static Widget animatedPlayPause(bool isPlaying) {
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 180),
      transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: child),
      child: isPlaying
          ? const Icon(Icons.pause_rounded, key: ValueKey('pause'))
          : const Icon(Icons.play_arrow_rounded, key: ValueKey('play')),
    );
  }

  static Widget animatedStop(bool isStoped) => stop;
}
