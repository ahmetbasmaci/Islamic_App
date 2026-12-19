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
import 'package:zad_almumin/core/utils/enums/enums.dart';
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
  AyahsAnswersType _answerType = AyahsAnswersType.buttons;
  int _callCount = 0;

  static final List<Ayah> _sampleAyahs = [
    Ayah(
      number: 1,
      numberInQuran: 8,
      text: 'الٓمٓ ۝ ذَٰلِكَ ٱلۡكِتَٰبُ لَا رَيۡبَۛ فِيهِۛ هُدٗى لِّلۡمُتَّقِينَ',
      juz: 1,
      page: 2,
      surahNumber: 2,
      surahName: 'سورة البقرة',
      haveSajda: false,
      isBasmalah: false,
      isMarked: false,
    ),
    Ayah(
      number: 255,
      numberInQuran: 262,
      text: 'ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ ٱلۡحَيُّ ٱلۡقَيُّومُ',
      juz: 3,
      page: 1,
      surahNumber: 2,
      surahName: 'سورة البقرة',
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

Widget _wrapForWidgetTest(Widget child) {
  return ScreenUtilInit(
    designSize: const Size(390, 844),
    minTextAdapt: true,
    builder: (context, _) => MaterialApp(
      navigatorKey: AppConstants.navigatorKey,
      locale: const Locale('ar'),
      supportedLocales: AppStrings.delegate.supportedLocales,
      localizationsDelegates: const [
        AppStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppThemes.themes.first,
      home: Directionality(
        textDirection: TextDirection.rtl,
        child: child,
      ),
    ),
  );
}

/// Fails immediately if ANY ErrorWidget was rendered in the tree
/// (in Release builds an ErrorWidget turns into a blank/grey box!).
void _expectNoErrorWidgets(WidgetTester tester) {
  expect(find.byType(ErrorWidget), findsNothing, reason: 'No widget should fail to build');
  expect(tester.takeException(), isNull, reason: 'No uncaught exception during widget build');
}

void main() {
  group('QuranQuestionsPage Widget Tests (regression for blank answers bug)', () {
    testWidgets('shows loading indicator safely before async data finishes (no LateInitializationError)',
        (tester) async {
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

      // Complete loading and settle animations
      completer.complete();
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      // Verify question text AND all 4 answer buttons are rendered with non-zero dimensions
      expect(find.byType(QuranQuestionsQuestionCard), findsOneWidget);
      expect(find.byType(QuranQuestionsButtonAnswers), findsOneWidget);
      expect(find.byType(QuranQuestionsButtonAnswerItem), findsNWidgets(4));

      for (int i = 0; i < 4; i++) {
        final size = tester.getSize(find.byType(QuranQuestionsButtonAnswerItem).at(i));
        expect(size.width, greaterThan(40));
        expect(size.height, greaterThan(40));
      }

      await cubit.close();
    });

    testWidgets('tapping the correct answer updates score and enables Next Question',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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

      final correctAyah = cubit.state.successQuestionAyah;
      final correctIdx = cubit.state.buttonModels.indexWhere(
        (m) => m.juz == correctAyah.juz && m.page == correctAyah.page,
      );
      expect(correctIdx, isNot(-1), reason: 'Correct option must exist in the 4 choices');

      await tester.tap(find.byType(QuranQuestionsButtonAnswerItem).at(correctIdx));
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      expect(cubit.state.trueAnswersCounter, 1);
      expect(cubit.state.ayahsAnswerStates, AyahsAnswerStates.currect);
      expect(find.text('السؤال التالي'), findsOneWidget);

      // Tap Next Question and ensure 4 fresh non-blank options render
      await tester.tap(find.text('السؤال التالي'));
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      expect(cubit.state.quastionNumber, 2);
      expect(find.byType(QuranQuestionsButtonAnswerItem), findsNWidgets(4));

      await cubit.close();
    });

    testWidgets('renders DropDown answer mode cleanly with confirm button and feedback',
        (tester) async {
      tester.view.physicalSize = const Size(1170, 2532);
      tester.view.devicePixelRatio = 3.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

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

      cubit.changeAnswerType(AyahsAnswersType.dropDownMenu);
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);

      expect(find.byType(QuranQuestionsDropDownAnswers), findsOneWidget);
      expect(find.text('اختر الجزء'), findsOneWidget);
      expect(find.text('اختر الصفحة في الجزء'), findsOneWidget);
      expect(find.text('تأكيد الإجابة'), findsOneWidget);

      await tester.tap(find.text('تأكيد الإجابة'));
      await tester.pumpAndSettle();
      _expectNoErrorWidgets(tester);
      expect(cubit.state.isPressed, isTrue);

      await cubit.close();
    });

    testWidgets('renders QuranQuestionsSettingsBottomSheetWidget cleanly without errors',
        (tester) async {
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
}
