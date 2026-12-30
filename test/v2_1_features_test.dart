import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/config/theme/app_themes.dart';
import 'package:zad_almumin/core/packages/local_storage/local_storage.dart';
import 'package:zad_almumin/core/services/app_review_service.dart';
import 'package:zad_almumin/core/services/mp3quran_timing_service.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_models.dart';
import 'package:zad_almumin/core/widget/share_card/share_card_preview_widget.dart';
import 'package:zad_almumin/features/khatmah/data/datasources/khatmah_local_data_source.dart';
import 'package:zad_almumin/features/khatmah/domain/entities/khatmah_plan.dart';
import 'package:zad_almumin/features/khatmah/presentation/cubit/khatmah_cubit.dart';
import 'package:zad_almumin/features/khatmah/presentation/widgets/home_khatmah_card.dart';
import 'package:zad_almumin/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:zad_almumin/features/quran/data/datasources/mushaf_qiraat_data_source.dart';
import 'package:zad_almumin/features/quran/domain/entities/mushaf_page_layout.dart';
import 'package:zad_almumin/features/quran/domain/entities/mutashabih_entry.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';
import 'package:zad_almumin/features/quran/presentation/cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';
import 'package:zad_almumin/features/quran/presentation/widgets/mushaf_lines/mushaf_15_line_page.dart';

class _InMemoryStorage implements ILocalStorage {
  final Map<String, dynamic> _data = {};

  @override
  T? read<T>(String key) {
    final val = _data[key];
    return val is T ? val : null;
  }

  @override
  Future<void> write(String key, dynamic value) async {
    _data[key] = value;
  }

  @override
  bool hasData(String key) => _data.containsKey(key);
}

class _FakeMushafQiraatDataSource implements IMushafQiraatDataSource {
  QiraahRiwayah _active = QiraahRiwayah.hafsAsim;
  QiraahRiwayah _compare = QiraahRiwayah.shubahAsim;
  bool _showDiffs = true;
  bool _largeText = false;
  MushafPaperTheme _theme = MushafPaperTheme.parchment;

  @override
  MushafPageLayout? getCachedPageLayout(int pageNumber) => null;

  @override
  Future<MushafPageLayout> getPageLayout(int pageNumber) =>
      Future.error('unused');

  @override
  Future<List<AyahDiffSummary>> getPageDiffs(
    int pageNumber, {
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  }) async =>
      const [];

  @override
  Future<List<AyahDiffSummary>> getAllDiffs({
    int? surahNumber,
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  }) async =>
      const [];

  @override
  Future<List<SurahDiffGroup>> getSurahsWithDiffs({
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  }) async =>
      const [];

  @override
  Future<List<WordDiffEntry>> getWordDiffsForSurah(
    int surahNumber, {
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  }) async =>
      const [];

  @override
  Future<List<WordDiffEntry>> getAllWordDiffs({
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  }) async =>
      const [];

  @override
  Future<String?> getOfflineMuyassarTafseer(int surahNumber, int ayahNumber) async =>
      null;

  @override
  Future<List<OfflineTafseerSearchHit>> searchQuranAndTafseerFts(
    String query, {
    bool tafseerOnly = false,
    int limit = 60,
  }) async =>
      const [];

  @override
  Future<Map<String, Object?>?> getRandomHadithRow() async => null;

  @override
  Future<List<Map<String, Object?>>> getAllQuranAyahRows() async => const [];

  @override
  Future<List<Map<String, Object?>>> getAllPageFirstAyahRows() async => const [];

  @override
  Future<List<Map<String, Object?>>> getAzkarRowsByCategory(String category) async => const [];

  @override
  Future<List<Map<String, Object?>>> getAllahNamesRows() async => const [];

  @override
  Future<List<Map<String, Object?>>> getTafseersCatalogRows() async => const [];

  @override
  Future<String?> getJsonBlob(String key) async => null;

  @override
  Future<Map<int, MushafPageLayout>> prefetchAdjacent(int pageNumber) async =>
      const {};

  @override
  QiraahRiwayah getSavedRiwayah() => _active;

  @override
  Future<void> saveRiwayah(QiraahRiwayah riwayah) async => _active = riwayah;

  @override
  QiraahRiwayah getSavedCompareRiwayah(QiraahRiwayah activeRiwayah) => _compare;

  @override
  Future<void> saveCompareRiwayah(QiraahRiwayah riwayah) async => _compare = riwayah;

  @override
  bool getSavedShowQiraatDiffs() => _showDiffs;

  @override
  Future<void> saveShowQiraatDiffs(bool showDiffs) async => _showDiffs = showDiffs;

  @override
  MushafPaperTheme getSavedPaperTheme() => _theme;

  @override
  Future<void> savePaperTheme(MushafPaperTheme theme) async => _theme = theme;

  @override
  bool getSavedLargeTextMode() => _largeText;

  @override
  Future<void> saveLargeTextMode(bool enabled) async => _largeText = enabled;

  @override
  bool getSavedShowTajweedColors() => false;

  @override
  Future<void> saveShowTajweedColors(bool enabled) async {}

  @override
  Future<List<MutashabihEntry>> getMutashabihatForAyah(
    int surahNumber,
    int ayahNumber,
  ) async =>
      const [];

  @override
  Future<List<MutashabihEntry>> getMutashabihatList({
    int? surahNumber,
    String? query,
    int limit = 80,
  }) async =>
      const [];

  @override
  Future<List<MutashabihEntry>> getRandomMutashabihatForQuiz({int limit = 20}) async =>
      const [];
}

Widget _wrapWithL10n(Widget child, {String lang = 'ar'}) {
  return MaterialApp(
    locale: Locale(lang),
    supportedLocales: AppStrings.delegate.supportedLocales,
    localizationsDelegates: const [
      AppStrings.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: Scaffold(body: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    for (final entry in {
      RiwayahCatalog.hafsFontFamily: 'assets/fonts/kfgqpc_hafs_v18.ttf',
      RiwayahCatalog.shubahFontFamily: 'assets/fonts/kfgqpc_shouba_v8.ttf',
      RiwayahCatalog.warshFontFamily: 'assets/fonts/kfgqpc_warsh_v10.ttf',
      RiwayahCatalog.qalunFontFamily: 'assets/fonts/kfgqpc_qaloon_v10.ttf',
    }.entries) {
      final bytes = File(entry.value).readAsBytesSync();
      final loader = FontLoader(entry.key)
        ..addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
      await loader.load();
    }
  });

  group('4-Riwayah pairwise diff bitmask & catalog', () {
    test('every pair of distinct Riwayat maps to a unique power-of-two bit', () {
      final seenBits = <int>{};
      for (final a in QiraahRiwayah.values) {
        expect(RiwayahCatalog.diffBitFor(a, a), equals(0));
        for (final b in QiraahRiwayah.values) {
          if (a == b) continue;
          final bitAB = RiwayahCatalog.diffBitFor(a, b);
          final bitBA = RiwayahCatalog.diffBitFor(b, a);
          expect(bitAB, equals(bitBA));
          expect(bitAB, greaterThan(0));
          expect(bitAB & (bitAB - 1), equals(0));
          seenBits.add(bitAB);
        }
      }
      expect(seenBits.length, equals(6));
    });

    test('isSameImamPair distinguishes Asim/Nafi from cross-Imam comparisons', () {
      expect(
        RiwayahCatalog.isSameImamPair(
          QiraahRiwayah.hafsAsim,
          QiraahRiwayah.shubahAsim,
        ),
        isTrue,
      );
      expect(
        RiwayahCatalog.isSameImamPair(
          QiraahRiwayah.warshNafi,
          QiraahRiwayah.qalunNafi,
        ),
        isTrue,
      );
      expect(
        RiwayahCatalog.isSameImamPair(
          QiraahRiwayah.warshNafi,
          QiraahRiwayah.hafsAsim,
        ),
        isFalse,
      );
      expect(
        RiwayahCatalog.isSameImamPair(
          QiraahRiwayah.qalunNafi,
          QiraahRiwayah.shubahAsim,
        ),
        isFalse,
      );
    });

    test('MushafWord resolves text & pairwise diff flags accurately across all 4 Riwayat', () {
      const word = MushafWord(
        id: 10,
        page: 1,
        lineNumber: 4,
        positionInLine: 0,
        surahNumber: 1,
        ayahNumber: 4,
        wordIndexInAyah: 0,
        isAyahEnd: false,
        hafsText: 'مَٰلِكِ',
        shubahText: null,
        warshText: 'مَلِكِ',
        qalunText: null,
        diffMask: RiwayahCatalog.diffBitHafsWarsh |
            RiwayahCatalog.diffBitHafsQalun |
            RiwayahCatalog.diffBitShubahWarsh |
            RiwayahCatalog.diffBitShubahQalun,
      );

      expect(word.textFor(QiraahRiwayah.hafsAsim), equals('مَٰلِكِ'));
      expect(word.textFor(QiraahRiwayah.shubahAsim), equals('مَٰلِكِ'));
      expect(word.textFor(QiraahRiwayah.warshNafi), equals('مَلِكِ'));
      expect(word.textFor(QiraahRiwayah.qalunNafi), equals('مَلِكِ'));

      expect(word.hasDiffBetween(QiraahRiwayah.hafsAsim, QiraahRiwayah.shubahAsim), isFalse);
      expect(word.hasDiffBetween(QiraahRiwayah.warshNafi, QiraahRiwayah.qalunNafi), isFalse);
      expect(word.hasDiffBetween(QiraahRiwayah.hafsAsim, QiraahRiwayah.warshNafi), isTrue);
      expect(word.hasDiffBetween(QiraahRiwayah.shubahAsim, QiraahRiwayah.qalunNafi), isTrue);
    });

    test('computeUniformPageMetrics works cleanly for Warsh and Qalun fonts', () {
      const layout = MushafPageLayout(
        pageNumber: 508,
        juz: 26,
        primarySurahNumber: 47,
        primarySurahNameAr: 'مُحَمَّد',
        diffWordsCount: 1,
        lines: [
          MushafLine(
            page: 508,
            lineNumber: 1,
            lineType: MushafLineType.ayah,
            surahNumber: 47,
            surahNameAr: 'مُحَمَّد',
            isCentered: false,
            words: [
              MushafWord(
                id: 1,
                page: 508,
                lineNumber: 1,
                positionInLine: 0,
                surahNumber: 47,
                ayahNumber: 12,
                wordIndexInAyah: 0,
                isAyahEnd: false,
                hafsText: 'إِنَّ',
                warshText: 'إِنَّ',
                qalunText: 'إِنَّ',
              ),
              MushafWord(
                id: 2,
                page: 508,
                lineNumber: 1,
                positionInLine: 1,
                surahNumber: 47,
                ayahNumber: 12,
                wordIndexInAyah: 1,
                isAyahEnd: false,
                hafsText: 'ٱللَّهَ',
                warshText: 'اِ۬للهَ',
                qalunText: 'اِ۬للهَ',
              ),
              MushafWord(
                id: 3,
                page: 508,
                lineNumber: 1,
                positionInLine: 2,
                surahNumber: 47,
                ayahNumber: 12,
                wordIndexInAyah: 2,
                isAyahEnd: false,
                hafsText: 'هُوَ',
                warshText: '',
                qalunText: '',
              ),
            ],
          ),
        ],
      );

      for (final p in RiwayahCatalog.all) {
        final metrics = Mushaf15LinePage.computeUniformPageMetrics(
          layout: layout,
          activeRiwayah: p.riwayah,
          compareRiwayah: p.counterpart,
          activeFont: p.fontFamily,
          showDiffs: true,
          lineMaxWidth: 346,
          frameMaxHeight: 676,
          isOpeningPage: false,
        );
        expect(metrics.fontSize, greaterThan(15.0));
        expect(metrics.scaleY, inInclusiveRange(1.0, 1.15));
      }
    });
  });

  group('KhatmahCubit lifecycle & streaks', () {
    test('starts 30-day plan, tracks daily wird, increments streak across days, completes Khatmah', () async {
      final storage = _InMemoryStorage();
      final cubit = KhatmahCubit(dataSource: KhatmahLocalDataSource(localStorage: storage));
      final day1 = DateTime(2026, 12, 1, 9, 0);
      final day2 = DateTime(2026, 12, 2, 10, 0);

      await cubit.startPlanByDays(targetDays: 30, startPage: 1, now: day1);
      expect(cubit.state.plan.isActive, isTrue);
      expect(cubit.state.plan.dailyPages, equals(21));

      await cubit.markPageCompleted(21, now: day1);
      expect(cubit.state.justCompletedDailyWird, isTrue);
      expect(cubit.state.plan.streakDays, equals(1));
      expect(cubit.state.plan.todayRemainingPages(day1), equals(0));
      expect(cubit.state.plan.nextPageToRead, equals(22));

      await cubit.markPageCompleted(30, now: day2);
      expect(cubit.state.plan.streakDays, equals(2));
      expect(cubit.state.plan.effectivePagesReadToday(day2), equals(9));

      await cubit.markPageCompleted(KhatmahPlan.totalMushafPages, now: day2);
      expect(cubit.state.justCompletedFullKhatmah, isTrue);
      expect(cubit.state.plan.completedKhatmahs, equals(1));
    });

    testWidgets('HomeKhatmahCard renders cleanly in both CTA and Active modes', (tester) async {
      final storage = _InMemoryStorage();
      final cubit = KhatmahCubit(dataSource: KhatmahLocalDataSource(localStorage: storage));

      await tester.pumpWidget(
        _wrapWithL10n(
          BlocProvider<KhatmahCubit>.value(
            value: cubit,
            child: const HomeKhatmahCard(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(HomeKhatmahCard), findsOneWidget);

      await cubit.startPlan(dailyPages: 10, startPage: 1);
      await tester.pumpAndSettle();
      expect(find.byType(LinearProgressIndicator), findsOneWidget);
    });
  });

  group('Kufi <-> Madani Akhir audio timing remapper', () {
    test('Al-Fatihah maps Kufi 1 to Basmalah (0ms), Kufi 2 to Madani 1, Kufi 3 to Madani 2, Kufi 7 to 6..7', () {
      const rawMadani = [
        AyahTimingSegment(ayahNumber: 1, startMs: 13190, endMs: 19240),
        AyahTimingSegment(ayahNumber: 2, startMs: 19330, endMs: 24100),
        AyahTimingSegment(ayahNumber: 3, startMs: 24180, endMs: 28930),
        AyahTimingSegment(ayahNumber: 4, startMs: 29030, endMs: 36000),
        AyahTimingSegment(ayahNumber: 5, startMs: 36100, endMs: 42000),
        AyahTimingSegment(ayahNumber: 6, startMs: 42100, endMs: 46000),
        AyahTimingSegment(ayahNumber: 7, startMs: 46100, endMs: 56000),
      ];
      const kufiMap = <List<num>>[
        [0, 0, 0.0],
        [1, 1, 0.0],
        [2, 2, 0.0],
        [3, 3, 0.0],
        [4, 4, 0.0],
        [5, 5, 0.0],
        [6, 7, 0.0],
      ];

      final remapped = Mp3QuranTimingService.remapMadaniTimingsToKufi(rawMadani, kufiMap);
      expect(remapped.length, equals(7));
      expect(Mp3QuranTimingService.findStartMsForAyah(remapped, 1), equals(0));
      expect(Mp3QuranTimingService.findStartMsForAyah(remapped, 2), equals(13190));
      expect(Mp3QuranTimingService.findStartMsForAyah(remapped, 3), equals(19330));
      expect(remapped[6].startMs, equals(42100));
      expect(remapped[6].endMs, equals(56000));
    });

    test('Al-Baqarah splits merged Madani 1 (الم + ذلك الكتاب) and maps Kufi 3 to exact Madani 2', () {
      const rawMadani = [
        AyahTimingSegment(ayahNumber: 1, startMs: 7010, endMs: 27080),
        AyahTimingSegment(ayahNumber: 2, startMs: 27160, endMs: 43300),
        AyahTimingSegment(ayahNumber: 3, startMs: 43370, endMs: 64585),
      ];
      const kufiMap = <List<num>>[
        [1, 1, 0.0],
        [1, 1, 0.244],
        [2, 2, 0.0],
        [3, 3, 0.0],
      ];

      final remapped = Mp3QuranTimingService.remapMadaniTimingsToKufi(rawMadani, kufiMap);
      expect(remapped.length, equals(4));
      expect(remapped[0].startMs, equals(7010));
      expect(remapped[1].startMs, greaterThan(remapped[0].startMs));
      expect(remapped[0].endMs, equals(remapped[1].startMs));
      expect(Mp3QuranTimingService.findStartMsForAyah(remapped, 3), equals(27160));
      expect(Mp3QuranTimingService.findStartMsForAyah(remapped, 4), equals(43370));
    });
  });

  group('AppReviewService gating', () {
    test('prompts only after min milestones and respects cooldown and lifetime cap', () {
      final service = AppReviewService(localStorage: _InMemoryStorage());
      final t0 = DateTime(2026, 12, 1);

      expect(
        service.shouldPrompt(milestoneCount: 2, promptCount: 0, lastPromptMs: 0, now: t0),
        isFalse,
      );
      expect(
        service.shouldPrompt(milestoneCount: 3, promptCount: 0, lastPromptMs: 0, now: t0),
        isTrue,
      );
      expect(
        service.shouldPrompt(
          milestoneCount: 5,
          promptCount: 1,
          lastPromptMs: t0.millisecondsSinceEpoch,
          now: t0.add(const Duration(days: 30)),
        ),
        isFalse,
      );
      expect(
        service.shouldPrompt(
          milestoneCount: 5,
          promptCount: 1,
          lastPromptMs: t0.millisecondsSinceEpoch,
          now: t0.add(const Duration(days: 65)),
        ),
        isTrue,
      );
      expect(
        service.shouldPrompt(
          milestoneCount: 10,
          promptCount: 2,
          lastPromptMs: t0.millisecondsSinceEpoch,
          now: t0.add(const Duration(days: 200)),
        ),
        isFalse,
      );
    });
  });

  group('ShareCardPreviewWidget rendering', () {
    testWidgets('renders Story 9:16 and Square 1:1 Ayah cards without overflow', (tester) async {
      const payload = ShareCardPayload(
        type: ShareCardType.ayah,
        mainText: 'بِسۡمِ ٱللَّهِ ٱلرَّحۡمَٰنِ ٱلرَّحِيمِ ٱلۡحَمۡدُ لِلَّهِ رَبِّ ٱلۡعَٰلَمِينَ',
        sourceLabel: 'سورة الفاتحة • آية ١',
        secondaryText: 'الحمد والثناء الكامل لله رب العالمين.',
        badgeLabel: 'حفص عن عاصم',
        fontFamily: 'kfgqpcHafs',
        plainTextFallback: 'بِسۡمِ ٱللَّهِ',
      );

      for (final fmt in ShareCardFormat.values) {
        await tester.pumpWidget(
          _wrapWithL10n(
            Center(
              child: FittedBox(
                child: ShareCardPreviewWidget(
                  payload: payload,
                  palette: ShareCardPalette.emeraldGold,
                  format: fmt,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(ShareCardPreviewWidget), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    });
  });

  group('OnboardingPage UI/UX Pro Max flow', () {
    for (final brightness in [Brightness.light, Brightness.dark]) {
      testWidgets(
        'renders all 3 steps cleanly on 375x667 in ${brightness.name} mode with swap, info dialog & Back navigation',
        (tester) async {
          tester.view.physicalSize = const Size(375, 667);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);

          final qiraatCubit = MushafQiraatCubit(
            dataSource: _FakeMushafQiraatDataSource(),
          );
          final theme = brightness == Brightness.dark
              ? AppThemes.themes[1]
              : AppThemes.themes[0];

          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('ar'),
              theme: theme,
              supportedLocales: AppStrings.delegate.supportedLocales,
              localizationsDelegates: const [
                AppStrings.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: BlocProvider<MushafQiraatCubit>.value(
                value: qiraatCubit,
                child: const OnboardingPage(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Step 1: all 4 Riwayat + swap + info modal
          expect(find.text('حفص'), findsWidgets);
          expect(find.text('شعبة'), findsWidgets);
          expect(find.text('ورش'), findsWidgets);
          expect(find.text('قالون'), findsWidgets);
          expect(find.byIcon(Icons.swap_horiz_rounded), findsOneWidget);
          expect(find.byIcon(Icons.info_outline_rounded), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Swap pair
          await tester.tap(find.byIcon(Icons.swap_horiz_rounded));
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);

          // Open & close info dialog
          await tester.tap(find.byIcon(Icons.info_outline_rounded));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsOneWidget);
          await tester.tap(find.text('تم'));
          await tester.pumpAndSettle();
          expect(find.byType(AlertDialog), findsNothing);

          // Advance to Step 2 and verify Back button appears
          await tester.tap(find.text('التالي'));
          await tester.pumpAndSettle();
          expect(find.text('السابق'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Advance to Step 3 (Khatmah) and verify Start Now CTA
          await tester.tap(find.text('التالي'));
          await tester.pumpAndSettle();
          expect(find.text('ابدأ القراءة الآن'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Back to Step 2
          await tester.tap(find.text('السابق'));
          await tester.pumpAndSettle();
          expect(find.text('التالي'), findsOneWidget);
          expect(tester.takeException(), isNull);

          await qiraatCubit.close();
        },
      );
    }
  });
}
