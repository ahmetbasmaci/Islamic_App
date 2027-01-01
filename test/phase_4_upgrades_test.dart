import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart' show Database;
import 'package:zad_almumin/config/local/l10n.dart';
import 'package:zad_almumin/core/database/database_manager.dart';
import 'package:zad_almumin/core/database/i_database_manager.dart';
import 'package:zad_almumin/core/database/tables/allah_names_favorite_table.dart';
import 'package:zad_almumin/core/database/tables/azkar_favorite_table.dart';
import 'package:zad_almumin/core/database/tables/tables.dart';
import 'package:zad_almumin/core/packages/local_storage/local_storage.dart';
import 'package:zad_almumin/core/services/app_backup_service.dart';
import 'package:zad_almumin/core/utils/resources/app_storage_keys.dart';
import 'package:zad_almumin/core/packages/audio_manager/audio_manager.dart';
import 'package:zad_almumin/core/packages/app_internet_connection/app_internet_connection.dart';
import 'package:zad_almumin/core/services/files_service.dart';
import 'package:zad_almumin/core/services/mp3quran_timing_service.dart';
import 'package:zad_almumin/core/utils/api/ayah/ayah_api.dart';
import 'package:zad_almumin/core/utils/api/consumer/consumer.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/features/quran/data/datasources/quran_audio_data_source.dart';
import 'package:zad_almumin/features/quran/data/models/ayah.dart';
import 'package:zad_almumin/features/quran/presentation/widgets/mushaf_lines/qiraat_diff_highlighter.dart';
import 'package:zad_almumin/features/pray_times/presentation/widgets/offline_city_picker_sheet.dart';
import 'package:zad_almumin/features/quran/data/datasources/mushaf_qiraat_data_source.dart';
import 'package:zad_almumin/features/quran/domain/entities/mushaf_page_layout.dart';
import 'package:zad_almumin/features/quran/domain/entities/mutashabih_entry.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';
import 'package:zad_almumin/features/quran/domain/services/qiraat_tawjeeh_resolver.dart';
import 'package:zad_almumin/features/quran/domain/services/quran_word_gloss_parser.dart';
import 'package:zad_almumin/features/quran/domain/services/tajweed_colorizer.dart';
import 'package:zad_almumin/features/quran/presentation/cubit/mushaf_qiraat/mushaf_qiraat_cubit.dart';
import 'package:zad_almumin/features/quran/presentation/widgets/mushaf_lines/mushaf_tajweed_legend_sheet.dart';
import 'package:zad_almumin/features/tadabbur/tadabbur.dart';

class _MemStorage implements ILocalStorage {
  final Map<String, dynamic> data = {};

  @override
  bool hasData(String key) => data.containsKey(key);

  @override
  T? read<T>(String key) {
    final v = data[key];
    return v is T ? v : null;
  }

  @override
  Future<void> write(String key, dynamic value) async => data[key] = value;
}

class _MemDbManager implements IDatabaseManager {
  final Map<String, List<Map<String, dynamic>>> tables = {};
  int _nextId = 1;

  @override
  Future<void> closeDatabase() async {}

  @override
  Future<int> deleteById({required String tableName, required int id}) async {
    final list = tables[tableName];
    if (list == null) return 0;
    final before = list.length;
    list.removeWhere((r) => r['id'] == id);
    return before - list.length;
  }

  @override
  Future<void> deleteDB() async => tables.clear();

  @override
  Future<int> deleteRowsWhere({
    required String tableName,
    required String column,
    required value,
  }) async {
    final list = tables[tableName];
    if (list == null) return 0;
    final before = list.length;
    list.removeWhere((r) => r[column] == value);
    return before - list.length;
  }

  @override
  Future<List<Map<String, dynamic>>> getAllRows({required String tableName}) async {
    return List<Map<String, dynamic>>.from(tables[tableName] ?? const []);
  }

  @override
  Future<Map<String, dynamic>> getFirstRowWhere({
    required String tableName,
    required String column,
    required value,
  }) async {
    final rows = await getRowsWhere(
      tableName: tableName,
      column: column,
      value: value,
    );
    return rows.isEmpty ? <String, dynamic>{} : rows.first;
  }

  @override
  Future<Map<String, dynamic>?> getRowById({
    required String tableName,
    required int id,
  }) async {
    final list = tables[tableName] ?? const [];
    for (final r in list) {
      if (r['id'] == id) return r;
    }
    return null;
  }

  @override
  Future<int> getRowCount({required String tableName}) async =>
      (tables[tableName] ?? const []).length;

  @override
  Future<List<Map<String, dynamic>>> getRowsWhere({
    required String tableName,
    required String column,
    required value,
  }) async {
    return (tables[tableName] ?? const [])
        .where((r) => r[column] == value)
        .toList();
  }

  @override
  Future<int> insert({
    required String tableName,
    required Map<String, dynamic> values,
  }) async {
    final list = tables.putIfAbsent(tableName, () => []);
    final row = Map<String, dynamic>.from(values);
    final id = (row['id'] as int?) ?? _nextId++;
    row['id'] = id;
    if (id >= _nextId) _nextId = id + 1;
    list.removeWhere((r) => r['id'] == id);
    list.add(row);
    return id;
  }

  @override
  Future<void> onCreate(Database db, int version, String creatString) async {}

  @override
  Future<void> onUpgrade(
    Database db,
    int oldVersion,
    int newVersion,
    String tableName,
    String creatString,
  ) async {}

  @override
  Future<List<Map<String, dynamic>>> rawQuery(String query) async => const [];

  @override
  Future<int> updateById({
    required String tableName,
    required Map<String, dynamic> values,
    required int id,
  }) async {
    final list = tables[tableName];
    if (list == null) return 0;
    final idx = list.indexWhere((r) => r['id'] == id);
    if (idx < 0) return 0;
    final updated = Map<String, dynamic>.from(values)..['id'] = id;
    list[idx] = updated;
    return 1;
  }
}

class _FakeMushafDs implements IMushafQiraatDataSource {
  bool showTajweed = false;

  @override
  MushafPageLayout? getCachedPageLayout(int pageNumber) => null;
  @override
  Future<MushafPageLayout> getPageLayout(int pageNumber) async =>
      MushafPageLayout(
        pageNumber: pageNumber,
        juz: 1,
        primarySurahNumber: 1,
        primarySurahNameAr: 'الفاتحة',
        lines: const [],
        diffWordsCount: 0,
      );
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
  QiraahRiwayah getSavedRiwayah() => QiraahRiwayah.hafsAsim;
  @override
  Future<void> saveRiwayah(QiraahRiwayah riwayah) async {}
  @override
  QiraahRiwayah getSavedCompareRiwayah(QiraahRiwayah activeRiwayah) =>
      QiraahRiwayah.shubahAsim;
  @override
  Future<void> saveCompareRiwayah(QiraahRiwayah riwayah) async {}
  @override
  bool getSavedShowQiraatDiffs() => true;
  @override
  Future<void> saveShowQiraatDiffs(bool showDiffs) async {}
  @override
  MushafPaperTheme getSavedPaperTheme() => MushafPaperTheme.parchment;
  @override
  Future<void> savePaperTheme(MushafPaperTheme theme) async {}
  @override
  bool getSavedLargeTextMode() => false;
  @override
  Future<void> saveLargeTextMode(bool enabled) async {}
  @override
  bool getSavedShowTajweedColors() => showTajweed;
  @override
  Future<void> saveShowTajweedColors(bool enabled) async => showTajweed = enabled;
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

Widget _wrapWithApp(Widget child, {Locale locale = const Locale('ar')}) {
  return MaterialApp(
    locale: locale,
    theme: ThemeData.light(useMaterial3: true),
    localizationsDelegates: const [
      AppStrings.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    supportedLocales: AppStrings.delegate.supportedLocales,
    home: Scaffold(body: child),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('TajweedColorizer across all 4 Riwayat', () {
    test('detects Madd, Qalqalah, Ghunnah, Iqlab, Ikhfa, Silent with zero lost chars', () {
      final samples = <String, TajweedRule>{
        'ٱلسَّمَآءِ': TajweedRule.madd,
        'يَدۡخُلُونَ': TajweedRule.qalqalah,
        'إِنَّ': TajweedRule.ghunnah,
        'مِنۢ': TajweedRule.iqlab,
        'ٱلشَّمۡسِ': TajweedRule.silent,
        'يُومِنُونَ': TajweedRule.qalqalah, // check zero loss even when no match
      };

      for (final entry in samples.entries) {
        final runs = TajweedColorizer.analyzeWord(entry.key);
        final rebuilt = runs.map((r) => r.text).join();
        expect(rebuilt, entry.key, reason: 'Concatenated spans must match verbatim');
        if (entry.key != 'يُومِنُونَ') {
          expect(
            runs.any((r) => r.rule == entry.value),
            isTrue,
            reason: 'Expected ${entry.value} in ${entry.key}',
          );
        }
      }

      // Cross-word Ikhfa & Idgham with Ghunnah
      final ikhfaRuns = TajweedColorizer.analyzeWord('مِن', nextWordText: 'قَبۡلُ');
      expect(ikhfaRuns.any((r) => r.rule == TajweedRule.ikhfa), isTrue);

      final ghunnahRuns = TajweedColorizer.analyzeWord('مِن', nextWordText: 'يَقُولُ');
      expect(ghunnahRuns.any((r) => r.rule == TajweedRule.ghunnah), isTrue);
    });
  });

  group('QuranWordGlossParser', () {
    test('extracts Jalalayn glosses and matches Uthmani dagger alif words', () {
      const sample =
          '«ذلك» أي هذا «الكتاب» الذي يقرؤه محمد «لا ريب» لا شك «بالغيب» بما غاب عنهم';
      final glosses = QuranWordGlossParser.extractAllGlosses(sample);
      expect(glosses.length, 4);

      final g1 = QuranWordGlossParser.findGlossForWord('ٱلۡكِتَٰبُ', sample);
      expect(g1, isNotNull);
      expect(g1!.phrase, 'الكتاب');

      final g2 = QuranWordGlossParser.findGlossForWord('بِٱلۡغَيۡبِ', sample);
      expect(g2, isNotNull);
      expect(g2!.phrase, 'بالغيب');
    });
  });

  group('QiraatTawjeehResolver', () {
    test('uses DB note for same-Imam pairs and deterministic note for cross-Imam pairs',
        () async {
      final s = await AppStrings.load(const Locale('ar'));
      const word = MushafWord(
        id: 1,
        page: 2,
        lineNumber: 3,
        positionInLine: 1,
        surahNumber: 2,
        ayahNumber: 3,
        wordIndexInAyah: 2,
        isAyahEnd: false,
        hafsText: 'بِمَآ',
        shubahText: 'بِمَآ',
        warshText: 'يُومِنُونَ',
        qalunText: 'يُؤْمِنُونَ',
        diffMask: 63,
        pronunciationNote: 'ملاحظة حفص وشعبة المعتمدة',
        warshQalunNote: 'ملاحظة ورش وقالون المعتمدة',
      );

      expect(
        QiraatTawjeehResolver.resolve(
          word: word,
          active: QiraahRiwayah.hafsAsim,
          compare: QiraahRiwayah.shubahAsim,
          s: s,
        ),
        'ملاحظة حفص وشعبة المعتمدة',
      );

      expect(
        QiraatTawjeehResolver.resolve(
          word: word,
          active: QiraahRiwayah.warshNafi,
          compare: QiraahRiwayah.qalunNafi,
          s: s,
        ),
        'ملاحظة ورش وقالون المعتمدة',
      );

      final cross = QiraatTawjeehResolver.resolve(
        word: word,
        active: QiraahRiwayah.hafsAsim,
        compare: QiraahRiwayah.warshNafi,
        s: s,
      );
      expect(cross, isNotNull);
      expect(cross!.isNotEmpty, isTrue);
    });
  });

  group('4-Mode Hifz Masking', () {
    test('masks accurately in off, hideAllWords, showFirstWordOnly, hideAyahEndings',
        () {
      final words = List.generate(
        6,
        (i) => MushafWord(
          id: i + 1,
          page: 1,
          lineNumber: 1,
          positionInLine: i + 1,
          surahNumber: 1,
          ayahNumber: 2,
          wordIndexInAyah: i + 1,
          isAyahEnd: false,
          hafsText: 'ك$i',
        ),
      );
      final bounds = (minIdx: 1, maxIdx: 6);

      final sOff = MushafQiraatState.initial();
      expect(sOff.isWordMasked(words[0], ayahBounds: bounds), isFalse);

      final sAll = sOff.copyWith(memorizationMode: MemorizationMaskMode.hideAllWords);
      expect(words.every((w) => sAll.isWordMasked(w, ayahBounds: bounds)), isTrue);

      final sFirst =
          sOff.copyWith(memorizationMode: MemorizationMaskMode.showFirstWordOnly);
      expect(sFirst.isWordMasked(words[0], ayahBounds: bounds), isFalse);
      expect(sFirst.isWordMasked(words[1], ayahBounds: bounds), isTrue);

      final sEnd =
          sOff.copyWith(memorizationMode: MemorizationMaskMode.hideAyahEndings);
      expect(sEnd.isWordMasked(words[0], ayahBounds: bounds), isFalse);
      expect(sEnd.isWordMasked(words[2], ayahBounds: bounds), isFalse);
      expect(sEnd.isWordMasked(words[3], ayahBounds: bounds), isTrue);
      expect(sEnd.isWordMasked(words[5], ayahBounds: bounds), isTrue);
    });
  });

  group('Tadabbur CRUD & AppBackupService v2 / v1 compatibility', () {
    test('supports CRUD, undo restore, Backup v2 round-trip and v1 restore', () async {
      final storage = _MemStorage();
      final db = _MemDbManager();
      final ds = TadabburLocalDataSource(databaseManager: db);
      final cubit = TadabburCubit(dataSource: ds);

      final saved = await cubit.saveNote(
        surahNumber: 2,
        ayahNumber: 255,
        pageNumber: 42,
        surahName: 'البقرة',
        ayahText: 'ٱللَّهُ لَآ إِلَٰهَ إِلَّا هُوَ',
        noteText: 'آية عظيمة تحفظ القلوب',
        tag: TadabburTag.reflection,
      );
      expect(cubit.state.notes.length, 1);
      expect(saved.id, isNotNull);

      cubit.setFilterTag(TadabburTag.action);
      expect(cubit.state.filteredNotes, isEmpty);
      cubit.setFilterTag(null);
      cubit.setSearchQuery('تحفظ');
      expect(cubit.state.filteredNotes.length, 1);

      await cubit.deleteNote(saved.id!);
      expect(cubit.state.notes, isEmpty);
      await cubit.restoreNote(saved);
      expect(cubit.state.notes.length, 1);

      await storage.write(AppStorageKeys.showTajweedColors, true);
      final backup = AppBackupService(localStorage: storage, databaseManager: db);
      final exported = await backup.exportBackupJson();
      final preview = backup.parseAndVerify(exported);
      expect(preview, isNotNull);
      expect(preview!.tadabburCount, 1);
      expect(preview.storageMap[AppStorageKeys.showTajweedColors], isTrue);

      // Restore into fresh storage & DB
      final freshStorage = _MemStorage();
      final freshDb = _MemDbManager();
      final freshBackup =
          AppBackupService(localStorage: freshStorage, databaseManager: freshDb);
      await freshBackup.restoreFromPreview(preview);
      expect(freshStorage.read<bool>(AppStorageKeys.showTajweedColors), isTrue);
      expect(
        (await freshDb.getAllRows(tableName: TadabburNoteTable.tableName)).length,
        1,
      );

      // Verify schemaVersion 1 backup stays backward-compatible
      final v1Map = Map<String, dynamic>.from(jsonDecode(exported) as Map)
        ..['schemaVersion'] = 1;
      final v1Preview = freshBackup.parseAndVerify(jsonEncode(v1Map));
      expect(v1Preview, isNotNull);

      await cubit.close();
    });
  });

  group('Phase 4 DB mutashabihat integrity', () {
    test('mushaf_qiraat.db contains populated mutashabihat table', () async {
      final result = await Process.run('python', [
        '-c',
        "import sqlite3, json; c=sqlite3.connect('assets/database/quran/mushaf_qiraat.db'); "
            "c.row_factory=sqlite3.Row; "
            "cnt=c.execute('SELECT COUNT(*) FROM mutashabihat').fetchone()[0]; "
            "row=dict(c.execute('SELECT * FROM mutashabihat LIMIT 1').fetchone()); "
            "print(json.dumps({'count': cnt, 'sample': row}, ensure_ascii=False))",
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final decoded = jsonDecode(result.stdout.toString().trim()) as Map;
      final count = decoded['count'] as int;
      final sample = Map<String, dynamic>.from(decoded['sample'] as Map);

      expect(count, greaterThan(1000));
      final entry = MutashabihEntry.fromMap(sample);
      expect(entry.ayahAText, isNotEmpty);
      expect(entry.ayahBText, isNotEmpty);
    });
  });

  group('Phase 3 & 4 Widget Smoke Tests', () {
    testWidgets('OfflineCityPickerSheet renders search and filters cities',
        (tester) async {
      await tester.pumpWidget(
        _wrapWithApp(const OfflineCityPickerSheet(currentCityId: null)),
      );
      await tester.pumpAndSettle();

      expect(find.byType(TextField), findsOneWidget);
      await tester.enterText(find.byType(TextField), 'إسطنبول');
      await tester.pumpAndSettle();
      expect(find.textContaining('إسطنبول'), findsWidgets);
    });

    testWidgets('MushafTajweedLegendSheet toggles Tajweed preference',
        (tester) async {
      final cubit = MushafQiraatCubit(dataSource: _FakeMushafDs())
        ..loadSavedPreferences();
      await tester.pumpWidget(
        _wrapWithApp(
          BlocProvider.value(
            value: cubit,
            child: const MushafTajweedLegendSheet(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SwitchListTile), findsOneWidget);
      expect(cubit.state.showTajweedColors, isFalse);
      await tester.tap(find.byType(SwitchListTile));
      await tester.pumpAndSettle();
      expect(cubit.state.showTajweedColors, isTrue);

      await cubit.close();
    });

    testWidgets('QiraatDiffHighlightedText preserves RTL order with zero WidgetSpans',
        (tester) async {
      const a = 'وَلَقَدۡ جَآءَكُم مُّوسَىٰ بِٱلۡبَيِّنَٰتِ ثُمَّ ٱتَّخَذۡتُمُ ٱلۡعِجۡلَ';
      const b = 'وَإِذۡ وَٰعَدۡنَا مُوسَىٰٓ أَرۡبَعِينَ لَيۡلَةٗ ثُمَّ ٱتَّخَذۡتُمُ ٱلۡعِجۡلَ';
      await tester.pumpWidget(
        _wrapWithApp(
          const QiraatDiffHighlightedText(
            text: a,
            counterpartText: b,
            fontFamily: RiwayahCatalog.hafsFontFamily,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final richText = tester.widget<RichText>(find.byType(RichText));
      final rootSpan = richText.text as TextSpan;
      final hasWidgetSpan = (rootSpan.children ?? const <InlineSpan>[])
          .any((span) => span is WidgetSpan);
      expect(hasWidgetSpan, isFalse);
      expect(rootSpan.toPlainText(), a);
    });
  });

  group('Single-ayah instant streaming & unified SQLite', () {
    test('AyahApi exposes direct single-ayah URLs for Hafs & Warsh and segment lookup', () {
      final api = AyahApi();
      expect(api.hasSingleAyahStreamUrl(QuranReader.alafasi), isTrue);
      expect(api.hasSingleAyahStreamUrl(QuranReader.warshAbdulBasit), isTrue);
      expect(api.hasSingleAyahStreamUrl(QuranReader.shubahAlHudhaifi), isFalse);
      expect(
        api.getSingleAyahStreamUrl(2, 51, QuranReader.warshAbdulBasit),
        'https://everyayah.com/data/warsh/warsh_Abdul_Basit_128kbps/002051.mp3',
      );
      const segs = [
        AyahTimingSegment(ayahNumber: 50, startMs: 1000, endMs: 4000),
        AyahTimingSegment(ayahNumber: 51, startMs: 4000, endMs: 9500),
      ];
      final seg51 = Mp3QuranTimingService.findSegmentForAyah(segs, 51);
      expect(seg51, isNotNull);
      expect(seg51!.startMs, 4000);
      expect(seg51.endMs, 9500);
    });

    test('QuranAudioDataSource plays single-ayah directly without loading whole surah',
        () async {
      final fakePlayer = _CaptureAudioPlayer();
      final ds = QuranAudioDataSource(
        audioService: fakePlayer,
        apiConsumer: _NoopApiConsumer(),
        fileService: _NoLocalFilesService(),
        ayahApi: AyahApi(),
        appInternetConnection: _OnlineConnection(),
      );
      final ayah = Ayah(
        numberInQuran: 58,
        number: 51,
        text: 'وَإِذۡ وَٰعَدۡنَا',
        juz: 1,
        page: 8,
        haveSajda: false,
        surahName: 'البقرة',
        surahNumber: 2,
        isBasmalah: false,
        isMarked: false,
      );
      await ds.playPauseMultibleAudio([ayah], 0, QuranReader.alafasi, (_, __) {});
      expect(fakePlayer.lastFiles.length, 1);
      expect(fakePlayer.lastFiles.first.path, endsWith('/002051.mp3'));
      expect(fakePlayer.lastTimings, isNull);
    });

    test('assets/database contains only mushaf_qiraat.db with all unified tables', () async {
      final jsonFiles = Directory('assets/database')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.json'))
          .toList();
      expect(jsonFiles, isEmpty, reason: 'No JSON database assets should remain');

      final res = await Process.run('python', [
        '-c',
        "import sqlite3, json; c=sqlite3.connect('assets/database/quran/mushaf_qiraat.db'); "
            "counts={t: c.execute(f'SELECT COUNT(*) FROM {t}').fetchone()[0] "
            "for t in ['quran_ayahs','hadiths','page_first_ayahs','azkar','allah_names','tafseers_catalog','app_json_blobs','mutashabihat']}; "
            "print(json.dumps(counts))",
      ]);
      expect(res.exitCode, 0, reason: '${res.stderr}');
      final counts = jsonDecode(res.stdout.toString().trim()) as Map<String, dynamic>;
      expect(counts['quran_ayahs'], 6349);
      expect(counts['hadiths'], 1895);
      expect(counts['page_first_ayahs'], 604);
      expect(counts['azkar'], 162);
      expect(counts['allah_names'], 98);
      expect(counts['tafseers_catalog'], 8);
      expect(counts['app_json_blobs'], 2);
      expect(counts['mutashabihat'], greaterThan(1000));
    });

    test('DatabaseManager v2->v3 onUpgrade DDL executes cleanly in real SQLite without duplicate IF NOT EXISTS',
        () async {
      final v2Tables = [
        QuranFavoriteTable.onCreateString,
        HadithFavoriteTable.onCreateString,
        AzkarFavoriteTable.onCreateString,
        AllahNamesFavoriteTable.onCreateString,
      ];
      final v3AllTables = [
        ...v2Tables,
        TadabburNoteTable.onCreateString,
      ];

      final upgradedSqls = v3AllTables
          .map(DatabaseManager.ensureCreateTableIfNotExists)
          .toList();

      for (final sql in upgradedSqls) {
        expect(
          RegExp(r'IF\s+NOT\s+EXISTS\s+IF\s+NOT\s+EXISTS', caseSensitive: false)
              .hasMatch(sql),
          isFalse,
          reason: 'Duplicate IF NOT EXISTS in DDL: $sql',
        );
        expect(
          RegExp(r'CREATE\s+TABLE\s+IF\s+NOT\s+EXISTS\b', caseSensitive: false)
              .hasMatch(sql),
          isTrue,
          reason: 'Upgrade DDL must be idempotent: $sql',
        );
      }

      // Execute actual v2 creation followed by v3 upgrade in real SQLite!
      final payload = jsonEncode({'v2': v2Tables, 'v3': upgradedSqls});
      final res = await Process.run('python', [
        '-c',
        'import sqlite3, json, sys\n'
            'data = json.loads(sys.argv[1])\n'
            'conn = sqlite3.connect(":memory:")\n'
            'for sql in data["v2"]:\n'
            '    conn.execute(sql)\n'
            'for sql in data["v3"]:\n'
            '    conn.execute(sql)\n'
            'tables = sorted(r[0] for r in conn.execute("SELECT name FROM sqlite_master WHERE type=\'table\' AND name NOT LIKE \'sqlite_%\'"))\n'
            'print(json.dumps(tables))',
        payload,
      ]);
      expect(res.exitCode, 0, reason: 'SQLite v2->v3 upgrade failed: ${res.stderr}');
      final createdTables = (jsonDecode(res.stdout.toString().trim()) as List).cast<String>();
      expect(
        createdTables,
        containsAll([
          QuranFavoriteTable.tableName,
          HadithFavoriteTable.tableName,
          AzkarFavoriteTable.tableName,
          AllahNamesFavoriteTable.tableName,
          TadabburNoteTable.tableName,
        ]),
      );
    });
  });
}

class _CaptureAudioPlayer implements IAudioPlayer {
  List<AudioFile> lastFiles = const [];
  List<AyahTimingSegment>? lastTimings;
  Duration? lastClipStart;
  Duration? lastClipEnd;

  @override
  Future<bool> playPauseMultibleAudio(
    List<AudioFile> audioFiles,
    int startAyahIndex,
    Function(Ayah complatedAyah, bool partEnded) onComplate, {
    bool loopPlaylist = false,
    bool loopSingleAyah = false,
    Duration? initialPosition,
    double? initialSeekRatio,
    Duration? clipStart,
    Duration? clipEnd,
    List<AyahTimingSegment>? ayahTimings,
    List<Ayah>? timingAyahs,
  }) async {
    lastFiles = audioFiles;
    lastTimings = ayahTimings;
    lastClipStart = clipStart;
    lastClipEnd = clipEnd;
    return true;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoopApiConsumer implements ApiConsumer {
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _NoLocalFilesService implements IFilesService {
  @override
  Future<void> ensureInitialized() async {}
  @override
  String ayahFromSurahPath(int surahNumber, int ayahNumber, QuranReader quranReader) =>
      '__missing__';
  @override
  String ayahPath(int surahNumber, int ayahNumber, QuranReader quranReader) =>
      '__missing__';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _OnlineConnection implements IAppInternetConnection {
  @override
  Future<AppConnectivityResult> checkAppConnectivity() async =>
      AppConnectivityResult.wifi;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
