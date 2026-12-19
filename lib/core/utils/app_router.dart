import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/core/widget/animations/app_motion.dart';
import 'package:zad_almumin/features/app_developer/app_developer.dart';
import 'package:zad_almumin/features/favorite/presentation/pages/favorite_page.dart';
import 'package:zad_almumin/features/qiraat_guide/qiraat_guide.dart';
import 'package:zad_almumin/features/quran_questions/presentation/pages/quran_questions_page.dart';
import 'package:zad_almumin/features/shell/presentation/pages/main_shell_page.dart';
import 'package:zad_almumin/features/shell/presentation/pages/more_page.dart';
import 'package:zad_almumin/features/tafseer/tafseer.dart';
import '../../features/alarm/alarm.dart';
import '../../features/home/home.dart';
import '../../features/pray_times/pray_times.dart';
import '../../features/quran/quran.dart';
import '../../features/settings/settings.dart';
import '../../features/azkar/azkar.dart';
import '../../features/onboarding/pages/onboarding_page.dart';
import '../../features/splash/pages/splash_page.dart';
import '../../src/injection_container.dart';
import 'resources/app_constants.dart';

enum AppRoutes {
  root("/Splash"),
  splash("/Splash"),

  // Primary Bottom Shell Tabs
  quran("/quran"),
  home("/home"),
  allAzkars("/allAzkars"),
  prayTimes("/prayTimes"),
  more("/more"),

  // Pushed Secondary Screens
  settings("/settings"),
  onboarding("/Onboarding"),
  azkar("/azkar"),
  alarm("/alarm"),
  qiraatGuide("/qiraatGuide"),
  tafseer("/tafseer"),
  quranReaderSurahDownloadScreen("/quranReaderSurahDownloadScreen"),
  quranQuestions("/quranQuestions"),
  appDeveloper("/appDeveloper"),
  favorite("/favorite"),
  ;

  const AppRoutes(this.path);
  final String path;

  bool get isRootShellTab =>
      this == AppRoutes.quran ||
      this == AppRoutes.home ||
      this == AppRoutes.allAzkars ||
      this == AppRoutes.prayTimes ||
      this == AppRoutes.more;
}

GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.root.path,
  navigatorKey: AppConstants.navigatorKey,
  observers: [
    BotToastNavigatorObserver(),
  ],
  debugLogDiagnostics: kDebugMode,
  routes: [
    GoRoute(
      path: AppRoutes.root.path,
      name: AppRoutes.root.name,
      builder: (context, state) => SplashPage(),
    ),
    GoRoute(
      path: AppRoutes.onboarding.path,
      name: AppRoutes.onboarding.name,
      pageBuilder: (context, state) => buildAppTransitionPage(
        state: state,
        child: const Onboardingpage(),
      ),
    ),

    // Primary 5-Tab Navigation Shell (preserves state across tabs)
    StatefulShellRoute.indexedStack(
      builder: (context, state, navigationShell) => MainShellPage(
        navigationShell: navigationShell,
      ),
      branches: [
        // Tab 0: Mushaf (Default Screen)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.quran.path,
              name: AppRoutes.quran.name,
              builder: (context, state) => BlocProvider(
                create: (context) => GetItManager.instance.quranReaderSurahDownloadCubit,
                child: const QuranPage(),
              ),
            ),
          ],
        ),

        // Tab 1: Daily Feed ("زاد اليوم" - formerly Home)
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.home.path,
              name: AppRoutes.home.name,
              builder: (context, state) => BlocProvider(
                create: (context) => GetItManager.instance.homeCubit,
                child: const HomePage(),
              ),
            ),
          ],
        ),

        // Tab 2: Azkar Hub
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.allAzkars.path,
              name: AppRoutes.allAzkars.name,
              builder: (context, state) => BlocProvider(
                create: (context) => GetItManager.instance.azkarCubit,
                child: const AllAzkarsPage(),
              ),
            ),
          ],
        ),

        // Tab 3: Prayer Times
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.prayTimes.path,
              name: AppRoutes.prayTimes.name,
              builder: (context, state) => const PrayTimesPage(),
            ),
          ],
        ),

        // Tab 4: More Hub
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: AppRoutes.more.path,
              name: AppRoutes.more.name,
              builder: (context, state) => const MorePage(),
            ),
          ],
        ),
      ],
    ),

    // Pushed Secondary Screens (always on top of the root navigator with animated transitions)
    GoRoute(
      parentNavigatorKey: AppConstants.navigatorKey,
      path: AppRoutes.settings.path,
      name: AppRoutes.settings.name,
      pageBuilder: (context, state) => buildAppTransitionPage(
        state: state,
        child: const SettingsPage(),
      ),
    ),
    GoRoute(
      parentNavigatorKey: AppConstants.navigatorKey,
      path: AppRoutes.azkar.path,
      name: AppRoutes.azkar.name,
      pageBuilder: (context, state) => buildAppTransitionPage(
        state: state,
        child: BlocProvider(
          create: (context) => GetItManager.instance.azkarCubit,
          child: AzkarPage(zikrCategoryModel: state.extra as ZikrCategoryModel),
        ),
      ),
    ),
    GoRoute(
      parentNavigatorKey: AppConstants.navigatorKey,
      path: AppRoutes.alarm.path,
      name: AppRoutes.alarm.name,
      pageBuilder: (context, state) => buildAppTransitionPage(
        state: state,
        child: BlocProvider(
          create: (context) => GetItManager.instance.alarmCubit,
          child: const AlarmPage(),
        ),
      ),
    ),
    GoRoute(
      parentNavigatorKey: AppConstants.navigatorKey,
      path: AppRoutes.qiraatGuide.path,
      name: AppRoutes.qiraatGuide.name,
      pageBuilder: (context, state) {
        final extra = state.extra;
        int? initialSurah;
        int initialTab = 0;
        if (extra is Map<String, dynamic>) {
          initialSurah = extra['surahNumber'] as int?;
          initialTab = (extra['tabIndex'] as int?) ?? 0;
        } else if (extra is int) {
          initialSurah = extra;
        }
        return buildAppTransitionPage(
          state: state,
          child: BlocProvider(
            create: (context) => GetItManager.instance.qiraatGuideCubit,
            child: QiraatGuidePage(
              initialSurahNumber: initialSurah,
              initialTabIndex: initialTab,
            ),
          ),
        );
      },
    ),
    GoRoute(
      parentNavigatorKey: AppConstants.navigatorKey,
      path: AppRoutes.tafseer.path,
      name: AppRoutes.tafseer.name,
      pageBuilder: (context, state) => buildAppTransitionPage(
        state: state,
        child: const TafseeerPage(),
      ),
    ),
    GoRoute(
      parentNavigatorKey: AppConstants.navigatorKey,
      path: AppRoutes.quranReaderSurahDownloadScreen.path,
      name: AppRoutes.quranReaderSurahDownloadScreen.name,
      pageBuilder: (context, state) => buildAppTransitionPage(
        state: state,
        child: BlocProvider(
          create: (context) => GetItManager.instance.quranReaderSurahDownloadCubit,
          child: QuranReaderSurahDownloadScreen(reader: state.extra as QuranReader),
        ),
      ),
    ),
    GoRoute(
      parentNavigatorKey: AppConstants.navigatorKey,
      path: AppRoutes.quranQuestions.path,
      name: AppRoutes.quranQuestions.name,
      pageBuilder: (context, state) => buildAppTransitionPage(
        state: state,
        child: const QuranQuestionsPage(),
      ),
    ),
    GoRoute(
      parentNavigatorKey: AppConstants.navigatorKey,
      path: AppRoutes.appDeveloper.path,
      name: AppRoutes.appDeveloper.name,
      pageBuilder: (context, state) => buildAppTransitionPage(
        state: state,
        child: BlocProvider(
          create: (context) => GetItManager.instance.appDeveloperCubit,
          child: const AppDeveloperPage(),
        ),
      ),
    ),
    GoRoute(
      parentNavigatorKey: AppConstants.navigatorKey,
      path: AppRoutes.favorite.path,
      name: AppRoutes.favorite.name,
      pageBuilder: (context, state) => buildAppTransitionPage(
        state: state,
        child: BlocProvider(
          create: (context) => GetItManager.instance.favoriteCubit,
          child: const FavoritePage(),
        ),
      ),
    ),
  ],
);
