import 'dart:async';

import 'package:zad_almumin/core/utils/app_router.dart';
import 'package:zad_almumin/main.dart' as app_main;

/// Dedicated simulator-only entrypoint used strictly by Codemagic's `ios-simulator`
/// workflow to record a clean screen walkthrough of the real app UI without
/// modifying `lib/main.dart` or production App Store builds.
Future<void> main() async {
  await app_main.main();
  unawaited(_runDemoTour());
}

Future<void> _runDemoTour() async {
  // Let the real initial Mushaf screen settle after launch
  await Future<void>.delayed(const Duration(seconds: 7));

  const stops = <(AppRoutes, int)>[
    (AppRoutes.tafseer, 4),
    (AppRoutes.prayTimes, 4),
    (AppRoutes.qibla, 4),
    (AppRoutes.hijriCalendar, 4),
    (AppRoutes.allAzkars, 4),
    (AppRoutes.tasbih, 4),
    (AppRoutes.home, 4),
    (AppRoutes.quranQuestions, 4),
    (AppRoutes.qiraatGuide, 4),
    (AppRoutes.more, 4),
    (AppRoutes.quran, 4),
  ];

  for (final (route, seconds) in stops) {
    try {
      appRouter.go(route.path);
    } catch (_) {
      // Keep the tour running even if a route requires transient state
    }
    await Future<void>.delayed(Duration(seconds: seconds));
  }
}
