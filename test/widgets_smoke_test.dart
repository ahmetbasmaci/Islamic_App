import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/error/failure/failure.dart';
import 'package:zad_almumin/core/services/prayer_auto_mute_config.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/features/alarm/presentation/widgets/prayer_auto_mute_card.dart';
import 'package:zad_almumin/features/alarm/presentation/widgets/prayer_auto_mute_sheet.dart';
import 'package:zad_almumin/core/utils/resources/app_constants.dart';
import 'package:zad_almumin/core/widget/modern_dropdown.dart';
import 'package:zad_almumin/features/app_developer/presentation/pages/app_developer_page.dart';
import 'package:zad_almumin/features/hijri_calendar/presentation/pages/hijri_calendar_page.dart';
import 'package:zad_almumin/features/quran/quran.dart';
import 'package:zad_almumin/features/quran_questions/quran_questions.dart';
import 'package:zad_almumin/features/shell/presentation/pages/sources_page.dart';
import 'package:zad_almumin/features/tasbih/presentation/pages/tasbih_page.dart';

class _FakeQuranQuestionRepository implements IQuranQuestionRepository {
  int _juzFrom = 1;
  int _juzTo = 30;
  int _pageFrom = 1;
  int _pageTo = 20;
  QuestionType _questionType = QuestionType.ayahInJuzAndPage;
  AyahsAnswersType _answerType = AyahsAnswersType.dropDownMenu;
  int _callCount = 0;

  static final List<Ayah> _sampleAyahs = [
    Ayah(
      number: 25,
      numberInQuran: 32,
      text: 'وَبَشِّرِ ٱلَّذِينَ ءَامَنُواْ وَعَمِلُواْ ٱلصَّٰلِحَٰتِ',
      juz: 1,
      page: 5,
      surahNumber: 2,
      surahName: 'سورة البقرة',
      haveSajda: false,
      isBasmalah: false,
      isMarked: false,
    ),
    Ayah(
      number: 38,
      numberInQuran: 531,
      text: 'وَٱلَّذِينَ يُنفِقُونَ أَمۡوَٰلَهُمۡ رِئَآءَ ٱلنَّاسِ',
      juz: 5,
      page: 4,
      surahNumber: 4,
      surahName: 'سورة النساء',
      haveSajda: false,
      isBasmalah: false,
      isMarked: false,
    ),
  ];

  @override
  Either<Failure, Ayah> getRandomPageStartAyah(
    int juzFrom,
    int juzTo,
    int pageFrom,
    int pageTo,
  ) {
    final ayah = _sampleAyahs[_callCount % _sampleAyahs.length];
    _callCount++;
    return Right(ayah);
  }

  @override
  Either<Failure, int?> get getAnswerType => Right(_answerType.index);

  @override
  Either<Failure, int?> get getJuzFrom => Right(_juzFrom);

  @override
  Either<Failure, int?> get getJuzTo => Right(_juzTo);

  @override
  Either<Failure, int?> get getPageFrom => Right(_pageFrom);

  @override
  Either<Failure, int?> get getPageTo => Right(_pageTo);

  @override
  Either<Failure, int?> get getQuestionType => Right(_questionType.index);

  @override
  Future<Either<Failure, Unit>> saveAnswerType(AyahsAnswersType answerType) async {
    _answerType = answerType;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> saveJuzFrom(int juzFrom) async {
    _juzFrom = juzFrom;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> saveJuzTo(int juzTo) async {
    _juzTo = juzTo;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> savePageFrom(int pageFrom) async {
    _pageFrom = pageFrom;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> savePageTo(int pageTo) async {
    _pageTo = pageTo;
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> saveQuestionType(QuestionType questionType) async {
    _questionType = questionType;
    return const Right(unit);
  }
}

QuranQuestionsCubit _createTestQuestionsCubit({
  Completer<void>? loadCompleter,
}) {
  final repo = _FakeQuranQuestionRepository();
  return QuranQuestionsCubit(
    quranQuestionGetRandomAyahUseCase: QuranQuestionGetRandomAyahUseCase(repository: repo),
    quranQuestionGetJuzToUseCase: QuranQuestionGetJuzToUseCase(repository: repo),
    quranQuestionSaveJuzToUseCase: QuranQuestionSaveJuzToUseCase(repository: repo),
    quranQuestionGetJuzFromUseCase: QuranQuestionGetJuzFromUseCase(repository: repo),
    quranQuestionSaveJuzFromUseCase: QuranQuestionSaveJuzFromUseCase(repository: repo),
    quranQuestionGetPageToUseCase: QuranQuestionGetPageToUseCase(repository: repo),
    quranQuestionSavePageToUseCase: QuranQuestionSavePageToUseCase(repository: repo),
    quranQuestionGetPageFromUseCase: QuranQuestionGetPageFromUseCase(repository: repo),
    quranQuestionSavePageFromUseCase: QuranQuestionSavePageFromUseCase(repository: repo),
    quranQuestionGetAnswerTypeUseCase: QuranQuestionGetAnswerTypeUseCase(repository: repo),
    quranQuestionSaveAnswerTypeUseCase: QuranQuestionSaveAnswerTypeUseCase(repository: repo),
    quranQuestionSaveQuestionTypeUseCase: QuranQuestionSaveQuestionTypeUseCase(repository: repo),
    quranQuestionGetQuestionTypeUseCase: QuranQuestionGetQuestionTypeUseCase(repository: repo),
    ensureDataLoaded: () => loadCompleter?.future ?? Future<void>.value(),
  );
}

Widget _wrapForWidgetTest(Widget child, {Locale locale = const Locale('ar')}) {
  return ScreenUtilInit(
    designSize: const Size(390, 844),
    minTextAdapt: true,
    builder: (context, _) => MaterialApp(
      navigatorKey: AppConstants.navigatorKey,
      locale: locale,
      supportedLocales: AppStrings.delegate.supportedLocales,
      localizationsDelegates: const [
        AppStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppThemes.themes.first,
      home: child,
    ),
  );
}

void _expectNoErrorWidgets(WidgetTester tester, [String? label]) {
  expect(find.byType(ErrorWidget), findsNothing, reason: '${label ?? ""} No widget should fail to build');
  final err = tester.takeException();
  expect(err, isNull, reason: '${label ?? ""} Exception: $err');
}

void _usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  group('QuranQuestionsPage 2-Step Quiz Widget Tests', () {
    testWidgets('shows loading indicator before async data finishes with zero LateInitializationError',
        (tester) async {
      _usePhoneViewport(tester);
      final completer = Completer<void>();
      final cubit = _createTestQuestionsCubit(loadCompleter: completer);

      await tester.pumpWidget(
        _wrapForWidgetTest(
          BlocProvider<QuranQuestionsCubit>.value(
            value: cubit,
            child: const QuranQuestionsPage(),
          ),
        ),
      );
      await tester.pump();
      _expectNoErrorWidgets(tester);
      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete();
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      // Default free-selection mode renders Juz 1..30 grid (Step 1)
      expect(find.byType(QuranQuestionsQuestionCard), findsOneWidget);
      expect(find.byType(QuranQuestionsDropDownAnswers), findsOneWidget);
      expect(find.text('اختر رقم الجزء'), findsOneWidget);

      await cubit.close();
    });

    testWidgets('Free 2-Step flow: correct Juz reveals Page grid, then correct Page increments score',
        (tester) async {
      _usePhoneViewport(tester);
      final cubit = _createTestQuestionsCubit();
      await tester.pumpWidget(
        _wrapForWidgetTest(
          BlocProvider<QuranQuestionsCubit>.value(
            value: cubit,
            child: const QuranQuestionsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      // Sample Ayah 1 is Juz 1, Page 5
      expect(cubit.state.answerStep, QuizAnswerStep.selectJuz);
      cubit.submitJuzAnswer(1);
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      // Should advance to Step 2 (selectPage) without marking quiz finished yet!
      expect(cubit.state.answerStep, QuizAnswerStep.selectPage);
      expect(cubit.state.juzAnsweredCorrectly, isTrue);
      expect(find.text('اختر رقم الصفحة في الجزء ١'), findsOneWidget);

      // Submit exact Page 5
      cubit.submitPageAnswer(5);
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      expect(cubit.state.answerStep, QuizAnswerStep.completed);
      expect(cubit.state.ayahsAnswerStates, AyahsAnswerStates.currect);
      expect(cubit.state.trueAnswersCounter, 1);
      expect(find.text('السؤال التالي'), findsOneWidget);

      await cubit.close();
    });

    testWidgets('4-Choice buttons mode also follows 2-Step Juz then Page cleanly', (tester) async {
      _usePhoneViewport(tester);
      final cubit = _createTestQuestionsCubit();
      await tester.pumpWidget(
        _wrapForWidgetTest(
          BlocProvider<QuranQuestionsCubit>.value(
            value: cubit,
            child: const QuranQuestionsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      cubit.changeAnswerType(AyahsAnswersType.buttons);
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      expect(find.byType(QuranQuestionsButtonAnswerItem), findsNWidgets(4));
      // Step 1: pick correct Juz (1)
      final juzOpt = cubit.state.buttonModels.firstWhere((m) => m.juz == 1);
      cubit.buttonAnswerPressed(juzOpt);
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      // Step 2: 4 unique Page choices containing Page 5
      expect(cubit.state.answerStep, QuizAnswerStep.selectPage);
      expect(find.byType(QuranQuestionsButtonAnswerItem), findsNWidgets(4));
      final pageOpt = cubit.state.buttonModels.firstWhere((m) => m.page == 5);
      cubit.buttonAnswerPressed(pageOpt);
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      expect(cubit.state.trueAnswersCounter, 1);
      expect(cubit.state.ayahsAnswerStates, AyahsAnswerStates.currect);

      await cubit.close();
    });

    testWidgets('renders QuranQuestionsSettingsBottomSheetWidget cleanly without errors',
        (tester) async {
      _usePhoneViewport(tester);
      final cubit = _createTestQuestionsCubit();
      await tester.pumpWidget(
        _wrapForWidgetTest(
          Scaffold(
            body: BlocProvider<QuranQuestionsCubit>.value(
              value: cubit,
              child: const SingleChildScrollView(
                child: QuranQuestionsSettingsBottomSheetWidget(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);
      expect(find.text('إعدادات الاختبار'), findsOneWidget);

      await cubit.close();
    });
  });

  group('Core Screen & Reusable Widget Build Integrity Tests', () {
    testWidgets('AppDeveloperPage (Support Page) renders cleanly and hides developer email',
        (tester) async {
      await tester.pumpWidget(_wrapForWidgetTest(const AppDeveloperPage()));
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      expect(find.text('تواصل مع فريق دعم زاد المؤمن'), findsOneWidget);
      expect(find.text('إرسال الرسالة'), findsOneWidget);
      expect(find.textContaining(AppConstants.developerEmail), findsNothing);
    });

    testWidgets('HijriCalendarPage renders Hijri date, grid & White Days section cleanly',
        (tester) async {
      await tester.pumpWidget(_wrapForWidgetTest(const HijriCalendarPage()));
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      expect(find.text('التقويم الهجري'), findsOneWidget);
      expect(find.text('الأيام البيض (١٣-١٤-١٥)'), findsOneWidget);
      expect(find.text('جمعة'), findsOneWidget);
    });

    testWidgets('TasbihPage renders counter and options cleanly', (tester) async {
      await tester.pumpWidget(_wrapForWidgetTest(const TasbihPage()));
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      expect(find.text('المسبحة الذكية'), findsOneWidget);
      expect(find.text('٣٣ تسبيحة'), findsOneWidget);
    });

    testWidgets('SourcesPage renders without build errors', (tester) async {
      await tester.pumpWidget(_wrapForWidgetTest(const SourcesPage()));
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      expect(find.text('المراجع والمصادر'), findsOneWidget);
    });

    testWidgets('PrayerAutoMuteCard, ShakeToSilenceCard & PrayerAutoMuteSheet render cleanly',
        (tester) async {
      _usePhoneViewport(tester);
      final settings = PrayerAutoMuteSettings.defaults().copyWith(enabled: true);
      await tester.pumpWidget(
        _wrapForWidgetTest(
          Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  PrayerAutoMuteCard(
                    settings: settings,
                    dndGranted: false,
                    isCurrentlyMuted: true,
                    onToggleEnabled: (_) {},
                    onOpenCustomizer: () {},
                    onRequestDndAccess: () {},
                    onUnmuteNow: () {},
                  ),
                  ShakeToSilenceCard(
                    enabled: true,
                    onChanged: (_) {},
                  ),
                  PrayerAutoMuteSheet(
                    initialSettings: settings,
                    todayPrayers: null,
                    dndGranted: true,
                    onRequestDndAccess: () {},
                    onSave: (_) {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      expect(find.text('كتم الهاتف تلقائياً وقت الصلاة'), findsOneWidget);
      expect(find.text('فك الكتم الآن'), findsOneWidget);
      expect(find.text('هزّ الهاتف لإيقاف الأذان والإشعارات'), findsOneWidget);
      expect(find.text('إعدادات كتم الهاتف وقت الصلاة'), findsOneWidget);
    });

    testWidgets('AppModernDropdown opens menu and selects option cleanly', (tester) async {
      int selected = 1;
      await tester.pumpWidget(
        _wrapForWidgetTest(
          Scaffold(
            body: Center(
              child: StatefulBuilder(
                builder: (context, setState) => SizedBox(
                  width: 180,
                  child: AppModernDropdown<int>(
                    value: selected,
                    items: const [
                      AppModernDropdownItem<int>(value: 1, label: 'خيار ١'),
                      AppModernDropdownItem<int>(value: 2, label: 'خيار ٢'),
                    ],
                    onChanged: (v) => setState(() => selected = v),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      await tester.tap(find.text('خيار ١'));
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      await tester.tap(find.text('خيار ٢'));
      await tester.pumpAndSettle();
      expect(selected, 2);
    });
  });

  group('Multi-Locale (English & Turkish) Widget Smoke Tests', () {
    for (final locale in const [Locale('en'), Locale('tr')]) {
      testWidgets('Core pages render cleanly without Arabic UI leaks in ${locale.languageCode}',
          (tester) async {
        _usePhoneViewport(tester);

        for (final page in const <Widget>[
          SourcesPage(),
          AppDeveloperPage(),
          HijriCalendarPage(),
          TasbihPage(),
        ]) {
          await tester.pumpWidget(_wrapForWidgetTest(page, locale: locale));
          await tester.pumpAndSettle();
          _expectNoErrorWidgets(tester, '${page.runtimeType} (${locale.languageCode})');
        }

        // Verify Quiz renders cleanly with translated labels in EN & TR
        final cubit = _createTestQuestionsCubit();
        await tester.pumpWidget(
          _wrapForWidgetTest(
            BlocProvider<QuranQuestionsCubit>.value(
              value: cubit,
              child: const QuranQuestionsPage(),
            ),
            locale: locale,
          ),
        );
        await tester.pumpAndSettle();
        _expectNoErrorWidgets(tester);
        // Arabic prompt should NOT appear when locale is EN or TR
        expect(find.text('اختر رقم الجزء'), findsNothing);
        await cubit.close();
      });
    }
  });
}
