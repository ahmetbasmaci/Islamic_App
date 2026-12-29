import 'dart:collection';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../../../core/packages/local_storage/local_storage.dart';
import '../../../../core/utils/resources/app_json_paths.dart';
import '../../../../core/utils/resources/app_storage_keys.dart';
import '../../domain/entities/mushaf_page_layout.dart';
import '../../domain/entities/qiraah_riwayah.dart';

class OfflineTafseerSearchHit {
  const OfflineTafseerSearchHit({
    required this.surahNumber,
    required this.surahNameAr,
    required this.ayahNumber,
    required this.page,
    required this.tafseerText,
  });

  final int surahNumber;
  final String surahNameAr;
  final int ayahNumber;
  final int page;
  final String tafseerText;
}

abstract class IMushafQiraatDataSource {
  MushafPageLayout? getCachedPageLayout(int pageNumber);
  Future<MushafPageLayout> getPageLayout(int pageNumber);
  Future<List<AyahDiffSummary>> getPageDiffs(
    int pageNumber, {
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  });
  Future<List<AyahDiffSummary>> getAllDiffs({
    int? surahNumber,
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  });
  Future<List<SurahDiffGroup>> getSurahsWithDiffs({
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  });
  Future<List<WordDiffEntry>> getWordDiffsForSurah(
    int surahNumber, {
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  });
  Future<List<WordDiffEntry>> getAllWordDiffs({
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  });
  Future<String?> getOfflineMuyassarTafseer(int surahNumber, int ayahNumber);
  Future<List<OfflineTafseerSearchHit>> searchQuranAndTafseerFts(
    String query, {
    bool tafseerOnly = false,
    int limit = 60,
  });
  Future<Map<int, MushafPageLayout>> prefetchAdjacent(int pageNumber);
  QiraahRiwayah getSavedRiwayah();
  Future<void> saveRiwayah(QiraahRiwayah riwayah);
  QiraahRiwayah getSavedCompareRiwayah(QiraahRiwayah activeRiwayah);
  Future<void> saveCompareRiwayah(QiraahRiwayah riwayah);
  bool getSavedShowQiraatDiffs();
  Future<void> saveShowQiraatDiffs(bool showDiffs);
  MushafPaperTheme getSavedPaperTheme();
  Future<void> savePaperTheme(MushafPaperTheme theme);
}

class MushafQiraatDataSource implements IMushafQiraatDataSource {
  static const String _dbFileName = 'mushaf_qiraat_v6.db';
  static const List<String> _legacyDbFileNames = [
    'mushaf_qiraat_v2.db',
    'mushaf_qiraat_v3.db',
    'mushaf_qiraat_v4.db',
    'mushaf_qiraat_v5.db',
  ];
  static const int _maxCachedPages = 40;
  static final RegExp _tashkilRegExp = RegExp(
    r'[\u0610-\u061A\u064B-\u065F\u0670\u06D6-\u06DC\u06DF-\u06E8\u06EA-\u06ED\u0640\u08F0-\u08F2]',
  );

  final ILocalStorage _localStorage;
  Database? _db;
  Future<Database>? _dbFuture;
  final LinkedHashMap<int, MushafPageLayout> _pageCache = LinkedHashMap();
  Map<int, String>? _surahNamesCache;

  MushafQiraatDataSource({required ILocalStorage localStorage})
      : _localStorage = localStorage;

  @override
  MushafPageLayout? getCachedPageLayout(int pageNumber) => _pageCache[pageNumber];

  Future<Database> _getDatabase() {
    if (_db != null && _db!.isOpen) return Future.value(_db!);
    return _dbFuture ??= _openDatabaseInternal();
  }

  Future<Database> _openDatabaseInternal() async {
    try {
      final databasesDir = await getDatabasesPath();
      final dbPath = p.join(databasesDir, _dbFileName);
      final file = File(dbPath);

      if (!await file.exists()) {
        await file.parent.create(recursive: true);
        final data = await rootBundle.load(AppJsonPaths.mushafQiraatDbPath);
        final bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
        await file.writeAsBytes(bytes, flush: true);

        for (final legacyName in _legacyDbFileNames) {
          final legacyFile = File(p.join(databasesDir, legacyName));
          if (await legacyFile.exists()) {
            try {
              await legacyFile.delete();
            } catch (_) {}
          }
        }
      }

      _db = await openDatabase(dbPath, readOnly: true);
      return _db!;
    } catch (e) {
      _dbFuture = null;
      rethrow;
    }
  }

  Future<Map<int, String>> _getSurahNames(Database db) async {
    if (_surahNamesCache != null) return _surahNamesCache!;
    final rows = await db.query('surahs', columns: ['surah_number', 'name_ar']);
    _surahNamesCache = {
      for (final row in rows) row['surah_number'] as int: row['name_ar'] as String,
    };
    return _surahNamesCache!;
  }

  @override
  Future<MushafPageLayout> getPageLayout(int pageNumber) async {
    final cached = _pageCache.remove(pageNumber);
    if (cached != null) {
      _pageCache[pageNumber] = cached;
      return cached;
    }

    final db = await _getDatabase();
    final results = await Future.wait<dynamic>([
      _getSurahNames(db),
      db.query(
        'mushaf_lines',
        where: 'page = ?',
        whereArgs: [pageNumber],
        orderBy: 'line_number ASC',
      ),
      db.query(
        'mushaf_words',
        where: 'page = ?',
        whereArgs: [pageNumber],
        orderBy: 'line_number ASC, position_in_line ASC',
      ),
    ]);

    final surahNames = results[0] as Map<int, String>;
    final lineRows = results[1] as List<Map<String, Object?>>;
    final wordRows = results[2] as List<Map<String, Object?>>;

    final wordsByLine = <int, List<MushafWord>>{};
    int diffWordsCount = 0;
    for (final row in wordRows) {
      final word = MushafWord.fromMap(row);
      if (word.hasDiffBetweenHafsAndShubah) {
        diffWordsCount++;
      }
      wordsByLine.putIfAbsent(word.lineNumber, () => []).add(word);
    }

    final lines = <MushafLine>[];
    int primarySurahNumber = 1;
    for (final row in lineRows) {
      final lineNumber = row['line_number'] as int;
      final surahNumber = row['surah_number'] as int;
      if (lines.isEmpty) {
        primarySurahNumber = surahNumber;
      }
      lines.add(
        MushafLine(
          page: pageNumber,
          lineNumber: lineNumber,
          lineType: _parseLineType(row['line_type'] as String),
          surahNumber: surahNumber,
          surahNameAr: surahNames[surahNumber] ?? '',
          isCentered: (row['is_centered'] as int) == 1,
          words: wordsByLine[lineNumber] ?? const [],
        ),
      );
    }

    final juz = _fallbackJuzForPage(pageNumber);

    final layout = MushafPageLayout(
      pageNumber: pageNumber,
      juz: juz,
      primarySurahNumber: primarySurahNumber,
      primarySurahNameAr: surahNames[primarySurahNumber] ?? '',
      lines: lines,
      diffWordsCount: diffWordsCount,
    );

    _pageCache[pageNumber] = layout;
    if (_pageCache.length > _maxCachedPages) {
      _pageCache.remove(_pageCache.keys.first);
    }

    return layout;
  }

  @override
  Future<Map<int, MushafPageLayout>> prefetchAdjacent(int pageNumber) async {
    final loaded = <int, MushafPageLayout>{};
    for (final neighbor in [pageNumber + 1, pageNumber - 1, pageNumber + 2, pageNumber - 2]) {
      if (neighbor >= 1 && neighbor <= 604) {
        try {
          loaded[neighbor] = await getPageLayout(neighbor);
        } catch (_) {}
      }
    }
    return loaded;
  }

  String _noteColumnForPair(QiraahRiwayah a, QiraahRiwayah b) {
    final bit = RiwayahCatalog.diffBitFor(a, b);
    if (bit == RiwayahCatalog.diffBitHafsShubah) return 'w.pronunciation_note';
    if (bit == RiwayahCatalog.diffBitWarshQalun) return 'w.warsh_qalun_note';
    return 'NULL';
  }

  @override
  Future<List<AyahDiffSummary>> getPageDiffs(
    int pageNumber, {
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  }) async {
    final bit = RiwayahCatalog.diffBitFor(primary, secondary);
    if (bit == 0) return const [];
    final db = await _getDatabase();

    if (bit == RiwayahCatalog.diffBitHafsShubah) {
      final rows = await db.rawQuery(
        '''
        SELECT d.surah_number, s.name_ar, d.ayah_number, d.page, d.juz,
               d.hafs_ayah AS primary_ayah, d.shubah_ayah AS secondary_ayah, d.diff_count
        FROM ayah_diffs d
        LEFT JOIN surahs s ON s.surah_number = d.surah_number
        WHERE d.page = ?
        ORDER BY d.surah_number ASC, d.ayah_number ASC
        ''',
        [pageNumber],
      );
      return rows
          .map((r) => AyahDiffSummary.fromMap(r, primaryRiwayah: primary, secondaryRiwayah: secondary))
          .toList();
    }

    return _queryPairAyahDiffs(
      db: db,
      primary: primary,
      secondary: secondary,
      bit: bit,
      pageNumber: pageNumber,
    );
  }

  @override
  Future<List<AyahDiffSummary>> getAllDiffs({
    int? surahNumber,
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  }) async {
    final bit = RiwayahCatalog.diffBitFor(primary, secondary);
    if (bit == 0) return const [];
    final db = await _getDatabase();

    if (bit == RiwayahCatalog.diffBitHafsShubah) {
      final whereClause = surahNumber != null ? 'WHERE d.surah_number = ?' : '';
      final args = surahNumber != null ? [surahNumber] : <Object?>[];
      final rows = await db.rawQuery(
        '''
        SELECT d.surah_number, s.name_ar, d.ayah_number, d.page, d.juz,
               d.hafs_ayah AS primary_ayah, d.shubah_ayah AS secondary_ayah, d.diff_count
        FROM ayah_diffs d
        LEFT JOIN surahs s ON s.surah_number = d.surah_number
        $whereClause
        ORDER BY d.surah_number ASC, d.ayah_number ASC
        ''',
        args,
      );
      return rows
          .map((r) => AyahDiffSummary.fromMap(r, primaryRiwayah: primary, secondaryRiwayah: secondary))
          .toList();
    }

    return _queryPairAyahDiffs(
      db: db,
      primary: primary,
      secondary: secondary,
      bit: bit,
      surahNumber: surahNumber,
      limit: surahNumber == null ? 250 : null,
    );
  }

  Future<List<AyahDiffSummary>> _queryPairAyahDiffs({
    required Database db,
    required QiraahRiwayah primary,
    required QiraahRiwayah secondary,
    required int bit,
    int? pageNumber,
    int? surahNumber,
    int? limit,
  }) async {
    final pCol = RiwayahCatalog.dbColumnFor(primary).replaceAll('hafs_text', 'w.hafs_text').replaceAll('shubah_text', 'w.shubah_text').replaceAll('warsh_text', 'w.warsh_text').replaceAll('qalun_text', 'w.qalun_text');
    final sCol = RiwayahCatalog.dbColumnFor(secondary).replaceAll('hafs_text', 'w.hafs_text').replaceAll('shubah_text', 'w.shubah_text').replaceAll('warsh_text', 'w.warsh_text').replaceAll('qalun_text', 'w.qalun_text');

    final filters = <String>['w.is_ayah_end = 0', '(w.diff_mask & ?) != 0'];
    final args = <Object?>[bit];
    if (pageNumber != null) {
      filters.add('w.page = ?');
      args.add(pageNumber);
    }
    if (surahNumber != null) {
      filters.add('w.surah_number = ?');
      args.add(surahNumber);
    }
    final limitSql = limit != null ? 'LIMIT $limit' : '';

    final diffAyahRows = await db.rawQuery(
      '''
      SELECT w.surah_number, w.ayah_number, MIN(w.page) AS page, COUNT(*) AS diff_count
      FROM mushaf_words w
      WHERE ${filters.join(' AND ')}
      GROUP BY w.surah_number, w.ayah_number
      ORDER BY w.surah_number ASC, w.ayah_number ASC
      $limitSql
      ''',
      args,
    );
    if (diffAyahRows.isEmpty) return const [];

    final surahNames = await _getSurahNames(db);
    final results = <AyahDiffSummary>[];
    for (final row in diffAyahRows) {
      final sn = row['surah_number'] as int;
      final an = row['ayah_number'] as int;
      final pg = row['page'] as int;
      final cnt = row['diff_count'] as int;
      final wordRows = await db.rawQuery(
        '''
        SELECT $pCol AS p_tok, $sCol AS s_tok
        FROM mushaf_words w
        WHERE w.surah_number = ? AND w.ayah_number = ? AND w.is_ayah_end = 0
        ORDER BY w.word_index_in_ayah ASC
        ''',
        [sn, an],
      );
      final pText = wordRows
          .map((e) => (e['p_tok'] as String?) ?? '')
          .where((e) => e.isNotEmpty)
          .join(' ');
      final sText = wordRows
          .map((e) => (e['s_tok'] as String?) ?? '')
          .where((e) => e.isNotEmpty)
          .join(' ');

      results.add(
        AyahDiffSummary.pair(
          surahNumber: sn,
          surahNameAr: surahNames[sn] ?? '',
          ayahNumber: an,
          page: pg,
          juz: _fallbackJuzForPage(pg),
          primaryAyah: pText,
          secondaryAyah: sText,
          primaryRiwayah: primary,
          secondaryRiwayah: secondary,
          diffCount: cnt,
        ),
      );
    }
    return results;
  }

  @override
  Future<List<SurahDiffGroup>> getSurahsWithDiffs({
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  }) async {
    final bit = RiwayahCatalog.diffBitFor(primary, secondary);
    if (bit == 0) return const [];
    final db = await _getDatabase();
    final rows = await db.rawQuery(
      '''
      SELECT w.surah_number, s.name_ar, s.start_page, COUNT(*) AS diff_words_count
      FROM mushaf_words w
      LEFT JOIN surahs s ON s.surah_number = w.surah_number
      WHERE (w.diff_mask & ?) != 0 AND w.is_ayah_end = 0
      GROUP BY w.surah_number
      ORDER BY w.surah_number ASC
      ''',
      [bit],
    );
    return rows.map(SurahDiffGroup.fromMap).toList();
  }

  @override
  Future<List<WordDiffEntry>> getWordDiffsForSurah(
    int surahNumber, {
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  }) async {
    final bit = RiwayahCatalog.diffBitFor(primary, secondary);
    if (bit == 0) return const [];
    final db = await _getDatabase();
    final pCol = RiwayahCatalog.dbColumnFor(primary).replaceAll('hafs_text', 'w.hafs_text').replaceAll('shubah_text', 'w.shubah_text').replaceAll('warsh_text', 'w.warsh_text').replaceAll('qalun_text', 'w.qalun_text');
    final sCol = RiwayahCatalog.dbColumnFor(secondary).replaceAll('hafs_text', 'w.hafs_text').replaceAll('shubah_text', 'w.shubah_text').replaceAll('warsh_text', 'w.warsh_text').replaceAll('qalun_text', 'w.qalun_text');
    final noteCol = _noteColumnForPair(primary, secondary);

    final rows = await db.rawQuery(
      '''
      SELECT w.id, w.surah_number, s.name_ar, w.ayah_number, w.page,
             $pCol AS primary_word, $sCol AS secondary_word,
             w.diff_category, $noteCol AS pair_note
      FROM mushaf_words w
      LEFT JOIN surahs s ON s.surah_number = w.surah_number
      WHERE w.surah_number = ? AND (w.diff_mask & ?) != 0 AND w.is_ayah_end = 0
      ORDER BY w.ayah_number ASC, w.word_index_in_ayah ASC
      ''',
      [surahNumber, bit],
    );
    return rows
        .map((r) => WordDiffEntry.fromMap(r, primaryRiwayah: primary, secondaryRiwayah: secondary))
        .toList();
  }

  @override
  Future<List<WordDiffEntry>> getAllWordDiffs({
    QiraahRiwayah primary = QiraahRiwayah.hafsAsim,
    QiraahRiwayah secondary = QiraahRiwayah.shubahAsim,
  }) async {
    final bit = RiwayahCatalog.diffBitFor(primary, secondary);
    if (bit == 0) return const [];
    final db = await _getDatabase();
    final pCol = RiwayahCatalog.dbColumnFor(primary).replaceAll('hafs_text', 'w.hafs_text').replaceAll('shubah_text', 'w.shubah_text').replaceAll('warsh_text', 'w.warsh_text').replaceAll('qalun_text', 'w.qalun_text');
    final sCol = RiwayahCatalog.dbColumnFor(secondary).replaceAll('hafs_text', 'w.hafs_text').replaceAll('shubah_text', 'w.shubah_text').replaceAll('warsh_text', 'w.warsh_text').replaceAll('qalun_text', 'w.qalun_text');
    final noteCol = _noteColumnForPair(primary, secondary);

    final rows = await db.rawQuery(
      '''
      SELECT w.id, w.surah_number, s.name_ar, w.ayah_number, w.page,
             $pCol AS primary_word, $sCol AS secondary_word,
             w.diff_category, $noteCol AS pair_note
      FROM mushaf_words w
      LEFT JOIN surahs s ON s.surah_number = w.surah_number
      WHERE (w.diff_mask & ?) != 0 AND w.is_ayah_end = 0
      ORDER BY w.surah_number ASC, w.ayah_number ASC, w.word_index_in_ayah ASC
      LIMIT 400
      ''',
      [bit],
    );
    return rows
        .map((r) => WordDiffEntry.fromMap(r, primaryRiwayah: primary, secondaryRiwayah: secondary))
        .toList();
  }

  @override
  Future<String?> getOfflineMuyassarTafseer(int surahNumber, int ayahNumber) async {
    final db = await _getDatabase();
    final rows = await db.query(
      'tafseer_muyassar',
      columns: ['tafseer_text'],
      where: 'surah_number = ? AND ayah_number = ?',
      whereArgs: [surahNumber, ayahNumber],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['tafseer_text'] as String?;
  }

  @override
  Future<List<OfflineTafseerSearchHit>> searchQuranAndTafseerFts(
    String query, {
    bool tafseerOnly = false,
    int limit = 60,
  }) async {
    final normalized = normalizeArabicQuery(query);
    if (normalized.length < 2) return const [];

    final db = await _getDatabase();
    final surahNames = await _getSurahNames(db);
    final tokens = normalized.split(' ').where((t) => t.isNotEmpty).toList();
    if (tokens.isEmpty) return const [];

    final matchExpr = tokens
        .map((t) {
          final safe = t.replaceAll('"', '');
          return tafseerOnly ? 'tafseer_clean:"$safe"*' : '"$safe"*';
        })
        .join(' ');

    List<Map<String, Object?>> rows;
    try {
      rows = await db.rawQuery(
        '''
        SELECT t.surah_number, t.ayah_number, t.page, t.tafseer_text
        FROM quran_tafseer_fts f
        JOIN tafseer_muyassar t ON t.id = f.rowid
        WHERE quran_tafseer_fts MATCH ?
        LIMIT ?
        ''',
        [matchExpr, limit],
      );
    } catch (_) {
      final likePattern = '%$normalized%';
      rows = await db.rawQuery(
        tafseerOnly
            ? '''
              SELECT surah_number, ayah_number, page, tafseer_text
              FROM tafseer_muyassar
              WHERE tafseer_clean LIKE ?
              LIMIT ?
              '''
            : '''
              SELECT surah_number, ayah_number, page, tafseer_text
              FROM tafseer_muyassar
              WHERE ayah_clean LIKE ? OR tafseer_clean LIKE ?
              LIMIT ?
              ''',
        tafseerOnly ? [likePattern, limit] : [likePattern, likePattern, limit],
      );
    }

    return rows.map((row) {
      final sNum = row['surah_number'] as int;
      return OfflineTafseerSearchHit(
        surahNumber: sNum,
        surahNameAr: surahNames[sNum] ?? 'سورة $sNum',
        ayahNumber: row['ayah_number'] as int,
        page: row['page'] as int,
        tafseerText: (row['tafseer_text'] as String?) ?? '',
      );
    }).toList();
  }

  static String normalizeArabicQuery(String raw) {
    final stripped = raw
        .replaceAll(_tashkilRegExp, '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ٱ', 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll('ؤ', 'و')
        .replaceAll('ئ', 'ي')
        .replaceAll(RegExp(r'[^\u0621-\u064A0-9\s]'), ' ');
    return stripped.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  @override
  QiraahRiwayah getSavedRiwayah() {
    final raw = _localStorage.read<String>(AppStorageKeys.selectedRiwayah);
    return RiwayahCatalog.fromStorageKey(raw);
  }

  @override
  Future<void> saveRiwayah(QiraahRiwayah riwayah) async {
    final profile = RiwayahCatalog.byType(riwayah);
    await _localStorage.write(AppStorageKeys.selectedRiwayah, profile.storageKey);
  }

  @override
  QiraahRiwayah getSavedCompareRiwayah(QiraahRiwayah activeRiwayah) {
    final raw = _localStorage.read<String>(AppStorageKeys.compareRiwayah);
    if (raw != null && raw.isNotEmpty) {
      final parsed = RiwayahCatalog.fromStorageKey(raw);
      if (parsed != activeRiwayah) return parsed;
    }
    return RiwayahCatalog.byType(activeRiwayah).counterpart;
  }

  @override
  Future<void> saveCompareRiwayah(QiraahRiwayah riwayah) async {
    final profile = RiwayahCatalog.byType(riwayah);
    await _localStorage.write(AppStorageKeys.compareRiwayah, profile.storageKey);
  }

  @override
  bool getSavedShowQiraatDiffs() {
    return _localStorage.read<bool>(AppStorageKeys.showQiraatDiffs) ?? true;
  }

  @override
  Future<void> saveShowQiraatDiffs(bool showDiffs) async {
    await _localStorage.write(AppStorageKeys.showQiraatDiffs, showDiffs);
  }

  @override
  MushafPaperTheme getSavedPaperTheme() {
    final raw = _localStorage.read<String>(AppStorageKeys.mushafPaperTheme);
    return MushafPaperTheme.fromStorageKey(raw);
  }

  @override
  Future<void> savePaperTheme(MushafPaperTheme theme) async {
    await _localStorage.write(AppStorageKeys.mushafPaperTheme, theme.name);
  }

  MushafLineType _parseLineType(String raw) {
    switch (raw) {
      case 'surah_header':
        return MushafLineType.surahHeader;
      case 'basmalah':
        return MushafLineType.basmalah;
      default:
        return MushafLineType.ayah;
    }
  }

  int _fallbackJuzForPage(int page) {
    const juzStartPages = [
      1, 22, 42, 62, 82, 102, 121, 142, 162, 182,
      201, 222, 242, 262, 282, 302, 322, 342, 362, 382,
      402, 422, 442, 462, 482, 502, 522, 542, 562, 582,
    ];
    for (int i = juzStartPages.length - 1; i >= 0; i--) {
      if (page >= juzStartPages[i]) return i + 1;
    }
    return 1;
  }
}
