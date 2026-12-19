import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/features/app_developer/app_developer.dart';
import 'package:zad_almumin/features/favorite/presentation/pages/favorite_page.dart';
import 'package:zad_almumin/features/qiraat_guide/qiraat_guide.dart';
import 'package:zad_almumin/features/quran_questions/presentation/pages/quran_questions_page.dart';
import 'package:zad_almumin/features/tafseer/tafseer.dart';
import '../../features/alarm/alarm.dart';
import '../../features/home/home.dart';
import '../../features/memorize/presentation/pages/memorize_page.dart';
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

  // Home
  home("/home"),

  // Settings
  settings("/settings"),

  onboarding("/Onboarding"),
  azkar("/azkar"),
  allAzkars("/allAzkars"),
  memorize("/memorize"),
  alarm("/alarm"),
  prayTimes("/prayTimes"),
  quran("/quran"),
  qiraatGuide("/qiraatGuide"),
  tafseer("/tafseer"),
  quranReaderSurahDownloadScreen("/quranReaderSurahDownloadScreen"),
  quranQuestions("/quranQuestions"),
  appDeveloper("/appDeveloper"),
  favorite("/favorite"),
  ;

  const AppRoutes(this.path);
  final String path;
}

GoRouter appRouter = GoRouter(
  initialLocation: AppRoutes.root.path,
  navigatorKey: AppConstants.navigatorKey,
  observers: [
    BotToastNavigatorObserver(), // Add BotToastObserver here
  ],
  debugLogDiagnostics: kDebugMode,
  routes: [
    //    GoRoute(
    //   path: Routes.root.path,
    //   name: Routes.root.name,
    //   redirect: (_, __) => Routes.signIn.path,
    // ),
    GoRoute(
      path: AppRoutes.root.path,
      name: AppRoutes.root.name,
      builder: (context, state) => SplashPage(),
    ),
    GoRoute(
      path: AppRoutes.onboarding.path,
      name: AppRoutes.onboarding.name,
      builder: (context, state) => const Onboardingpage(),
    ),
    GoRoute(
      path: AppRoutes.home.path,
      name: AppRoutes.home.name,
      builder: (context, state) => BlocProvider(
        create: (context) => GetItManager.instance.homeCubit,
        child: const HomePage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.settings.path,
      name: AppRoutes.settings.name,
      builder: (context, state) => const SettingsPage(),
    ),
    GoRoute(
      path: AppRoutes.azkar.path,
      name: AppRoutes.azkar.name,
      builder: (context, state) => BlocProvider(
        create: (context) => GetItManager.instance.azkarCubit,
        child: AzkarPage(zikrCategoryModel: state.extra as ZikrCategoryModel),
      ),
    ),
    GoRoute(
      path: AppRoutes.allAzkars.path,
      name: AppRoutes.allAzkars.name,
      builder: (context, state) => BlocProvider(
        create: (context) => GetItManager.instance.azkarCubit,
        child: const AllAzkarsPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.memorize.path,
      name: AppRoutes.memorize.name,
      builder: (context, state) => const MemorizePage(),
    ),
    GoRoute(
      path: AppRoutes.alarm.path,
      name: AppRoutes.alarm.name,
      builder: (context, state) => BlocProvider(
        create: (context) => GetItManager.instance.alarmCubit,
        child: const AlarmPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.prayTimes.path,
      name: AppRoutes.prayTimes.name,
      builder: (context, state) => const PrayTimesPage(),
    ),
    GoRoute(
      path: AppRoutes.quran.path,
      name: AppRoutes.quran.name,
      builder: (context, state) => BlocProvider(
        create: (context) => GetItManager.instance.quranReaderSurahDownloadCubit,
        child: const QuranPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.qiraatGuide.path,
      name: AppRoutes.qiraatGuide.name,
      builder: (context, state) {
        final extra = state.extra;
        int? initialSurah;
        int initialTab = 0;
        if (extra is Map<String, dynamic>) {
          initialSurah = extra['surahNumber'] as int?;
          initialTab = (extra['tabIndex'] as int?) ?? 0;
        } else if (extra is int) {
          initialSurah = extra;
        }
        return BlocProvider(
          create: (context) => GetItManager.instance.qiraatGuideCubit,
          child: QiraatGuidePage(
            initialSurahNumber: initialSurah,
            initialTabIndex: initialTab,
          ),
        );
      },
    ),
    GoRoute(
      path: AppRoutes.tafseer.path,
      name: AppRoutes.tafseer.name,
      builder: (context, state) => const TafseeerPage(),
    ),
    GoRoute(
      path: AppRoutes.quranReaderSurahDownloadScreen.path,
      name: AppRoutes.quranReaderSurahDownloadScreen.name,
      builder: (context, state) => BlocProvider(
        create: (context) => GetItManager.instance.quranReaderSurahDownloadCubit,
        child: QuranReaderSurahDownloadScreen(reader: state.extra as QuranReader),
      ),
    ),
    GoRoute(
      path: AppRoutes.quranQuestions.path,
      name: AppRoutes.quranQuestions.name,
      builder: (context, state) => const QuranQuestionsPage(),
    ),
    GoRoute(
      path: AppRoutes.appDeveloper.path,
      name: AppRoutes.appDeveloper.name,
      builder: (context, state) => BlocProvider(
        create: (context) => GetItManager.instance.appDeveloperCubit,
        child: const AppDeveloperPage(),
      ),
    ),
    GoRoute(
      path: AppRoutes.favorite.path,
      name: AppRoutes.favorite.name,
      builder: (context, state) => BlocProvider(
        create: (context) => GetItManager.instance.favoriteCubit,
        child: const FavoritePage(),
      ),
    ),
  ],
);
