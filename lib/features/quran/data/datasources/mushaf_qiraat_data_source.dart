import 'dart:collection';
import 'dart:io';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../../../../core/packages/local_storage/local_storage.dart';
import '../../../../core/utils/resources/app_json_paths.dart';
import '../../../../core/utils/resources/app_storage_keys.dart';
import '../../domain/entities/mushaf_page_layout.dart';
import '../../domain/entities/mutashabih_entry.dart';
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
  Future<Map<String, Object?>?> getRandomHadithRow();
  Future<List<Map<String, Object?>>> getAllQuranAyahRows();
  Future<List<Map<String, Object?>>> getAllPageFirstAyahRows();
  Future<List<Map<String, Object?>>> getAzkarRowsByCategory(String category);
  Future<List<Map<String, Object?>>> getAllahNamesRows();
  Future<List<Map<String, Object?>>> getTafseersCatalogRows();
  Future<String?> getJsonBlob(String key);
  Future<Map<int, MushafPageLayout>> prefetchAdjacent(int pageNumber);
  QiraahRiwayah getSavedRiwayah();
  Future<void> saveRiwayah(QiraahRiwayah riwayah);
  QiraahRiwayah getSavedCompareRiwayah(QiraahRiwayah activeRiwayah);
  Future<void> saveCompareRiwayah(QiraahRiwayah riwayah);
  bool getSavedShowQiraatDiffs();
  Future<void> saveShowQiraatDiffs(bool showDiffs);
  MushafPaperTheme getSavedPaperTheme();
  Future<void> savePaperTheme(MushafPaperTheme theme);
  bool getSavedLargeTextMode();
  Future<void> saveLargeTextMode(bool enabled);
  bool getSavedShowTajweedColors();
  Future<void> saveShowTajweedColors(bool enabled);
  Future<List<MutashabihEntry>> getMutashabihatForAyah(int surahNumber, int ayahNumber);
  Future<List<MutashabihEntry>> getMutashabihatList({
    int? surahNumber,
    String? query,
    int limit = 80,
  });
  Future<List<MutashabihEntry>> getRandomMutashabihatForQuiz({int limit = 20});
}

class MushafQiraatDataSource implements IMushafQiraatDataSource {
  static const String _dbFileName = 'mushaf_qiraat_v9.db';
  static const List<String> _legacyDbFileNames = [
    'mushaf_qiraat_v2.db',
    'mushaf_qiraat_v3.db',
    'mushaf_qiraat_v4.db',
    'mushaf_qiraat_v5.db',
    'mushaf_qiraat_v6.db',
    'mushaf_qiraat_v7.db',
    'mushaf_qiraat_v8.db',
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
    );
  }

  /// Single-query aggregation (zero N+1 queries, no arbitrary 250-row cap).
  /// Uses a subquery ordered by `word_index_in_ayah` so `GROUP_CONCAT` preserves
  /// exact word order inside every ayah across all 6 riwayah pairs.
  Future<List<AyahDiffSummary>> _queryPairAyahDiffs({
    required Database db,
    required QiraahRiwayah primary,
    required QiraahRiwayah secondary,
    required int bit,
    int? pageNumber,
    int? surahNumber,
    int? limit,
  }) async {
    final pCol = RiwayahCatalog.dbColumnFor(primary)
        .replaceAll('hafs_text', 'w.hafs_text')
        .replaceAll('shubah_text', 'w.shubah_text')
        .replaceAll('warsh_text', 'w.warsh_text')
        .replaceAll('qalun_text', 'w.qalun_text');
    final sCol = RiwayahCatalog.dbColumnFor(secondary)
        .replaceAll('hafs_text', 'w.hafs_text')
        .replaceAll('shubah_text', 'w.shubah_text')
        .replaceAll('warsh_text', 'w.warsh_text')
        .replaceAll('qalun_text', 'w.qalun_text');

    final innerWhere = <String>['w.is_ayah_end = 0'];
    final args = <Object?>[bit];
    if (pageNumber != null) {
      innerWhere.add(
        '(w.surah_number, w.ayah_number) IN ('
        'SELECT DISTINCT d.surah_number, d.ayah_number '
        'FROM mushaf_words d '
        'WHERE d.page = ? AND (d.diff_mask & ?) != 0 AND d.is_ayah_end = 0'
        ')',
      );
      args.add(pageNumber);
      args.add(bit);
    } else if (surahNumber != null) {
      innerWhere.add('w.surah_number = ?');
      args.add(surahNumber);
    } else {
      innerWhere.add(
        '(w.surah_number, w.ayah_number) IN ('
        'SELECT DISTINCT d.surah_number, d.ayah_number '
        'FROM mushaf_words d '
        'WHERE (d.diff_mask & ?) != 0 AND d.is_ayah_end = 0'
        ')',
      );
      args.add(bit);
    }
    final limitSql = limit != null ? 'LIMIT $limit' : '';

    final rows = await db.rawQuery(
      '''
      SELECT
        sub.surah_number,
        sub.ayah_number,
        MIN(sub.page) AS page,
        SUM(CASE WHEN (sub.diff_mask & ?) != 0 THEN 1 ELSE 0 END) AS diff_count,
        GROUP_CONCAT(sub.p_tok, ' ') AS primary_ayah,
        GROUP_CONCAT(sub.s_tok, ' ') AS secondary_ayah
      FROM (
        SELECT
          w.surah_number,
          w.ayah_number,
          w.page,
          w.diff_mask,
          $pCol AS p_tok,
          $sCol AS s_tok
        FROM mushaf_words w
        WHERE ${innerWhere.join(' AND ')}
        ORDER BY w.surah_number ASC, w.ayah_number ASC, w.word_index_in_ayah ASC
      ) sub
      GROUP BY sub.surah_number, sub.ayah_number
      HAVING diff_count > 0
      ORDER BY sub.surah_number ASC, sub.ayah_number ASC
      $limitSql
      ''',
      args,
    );
    if (rows.isEmpty) return const [];

    final surahNames = await _getSurahNames(db);
    return rows.map((row) {
      final sn = row['surah_number'] as int;
      final an = row['ayah_number'] as int;
      final pg = row['page'] as int;
      final cnt = row['diff_count'] as int;
      final pText = ((row['primary_ayah'] as String?) ?? '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      final sText = ((row['secondary_ayah'] as String?) ?? '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
      return AyahDiffSummary.pair(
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
      );
    }).toList(growable: false);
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

  int? _hadithCountCache;

  @override
  Future<Map<String, Object?>?> getRandomHadithRow() async {
    try {
      final db = await _getDatabase();
      _hadithCountCache ??= Sqflite.firstIntValue(
        await db.rawQuery('SELECT COUNT(*) FROM hadiths'),
      );
      final count = _hadithCountCache ?? 0;
      if (count <= 0) return null;
      final offset = Random().nextInt(count);
      final rows = await db.rawQuery(
        'SELECT book_name, chapter_name, hadith_number, sanad, text FROM hadiths LIMIT 1 OFFSET ?',
        [offset],
      );
      return rows.isEmpty ? null : rows.first;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<List<Map<String, Object?>>> getAllQuranAyahRows() async {
    final db = await _getDatabase();
    return db.query('quran_ayahs', orderBy: 'id ASC');
  }

  @override
  Future<List<Map<String, Object?>>> getAllPageFirstAyahRows() async {
    final db = await _getDatabase();
    return db.query('page_first_ayahs', orderBy: 'juz ASC, page ASC');
  }

  @override
  Future<List<Map<String, Object?>>> getAzkarRowsByCategory(String category) async {
    final db = await _getDatabase();
    return db.query(
      'azkar',
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'sort_order ASC',
    );
  }

  @override
  Future<List<Map<String, Object?>>> getAllahNamesRows() async {
    final db = await _getDatabase();
    return db.query('allah_names', orderBy: 'sort_order ASC');
  }

  @override
  Future<List<Map<String, Object?>>> getTafseersCatalogRows() async {
    final db = await _getDatabase();
    return db.query('tafseers_catalog', orderBy: 'id ASC');
  }

  @override
  Future<String?> getJsonBlob(String key) async {
    final db = await _getDatabase();
    final rows = await db.query(
      'app_json_blobs',
      columns: ['json_value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['json_value'] as String?;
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

  @override
  bool getSavedLargeTextMode() {
    return _localStorage.read<bool>(AppStorageKeys.mushafLargeTextMode) ?? false;
  }

  @override
  Future<void> saveLargeTextMode(bool enabled) async {
    await _localStorage.write(AppStorageKeys.mushafLargeTextMode, enabled);
  }

  @override
  bool getSavedShowTajweedColors() {
    return _localStorage.read<bool>(AppStorageKeys.showTajweedColors) ?? false;
  }

  @override
  Future<void> saveShowTajweedColors(bool enabled) async {
    await _localStorage.write(AppStorageKeys.showTajweedColors, enabled);
  }

  @override
  Future<List<MutashabihEntry>> getMutashabihatForAyah(
    int surahNumber,
    int ayahNumber,
  ) async {
    try {
      final db = await _getDatabase();
      final rows = await db.rawQuery(
        '''
        SELECT m.*,
               sa.name_ar AS surah_a_name,
               sb.name_ar AS surah_b_name
        FROM mutashabihat m
        LEFT JOIN surahs sa ON sa.surah_number = m.surah_a
        LEFT JOIN surahs sb ON sb.surah_number = m.surah_b
        WHERE m.surah_a = ? AND m.ayah_a = ?
        ORDER BY (CASE WHEN m.surah_a != m.surah_b THEN 1 ELSE 0 END) DESC,
                 m.similarity DESC
        ''',
        [surahNumber, ayahNumber],
      );
      return rows.map(MutashabihEntry.fromMap).toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<MutashabihEntry>> getMutashabihatList({
    int? surahNumber,
    String? query,
    int limit = 80,
  }) async {
    try {
      final db = await _getDatabase();
      final clauses = <String>['(m.surah_a < m.surah_b OR (m.surah_a = m.surah_b AND m.ayah_a < m.ayah_b))'];
      final args = <Object?>[];

      if (surahNumber != null && surahNumber > 0) {
        clauses.add('(m.surah_a = ? OR m.surah_b = ?)');
        args.add(surahNumber);
        args.add(surahNumber);
      }

      final trimmed = query?.trim() ?? '';
      if (trimmed.isNotEmpty) {
        final norm = normalizeArabicQuery(trimmed);
        final pattern = '%${norm.isNotEmpty ? norm : trimmed}%';
        final rawPattern = '%$trimmed%';
        clauses.add(
          '(m.shared_phrase LIKE ? OR sa.name_ar LIKE ? OR sb.name_ar LIKE ? OR m.ayah_a_text LIKE ? OR m.ayah_b_text LIKE ?)',
        );
        args.addAll([pattern, rawPattern, rawPattern, rawPattern, rawPattern]);
      }

      args.add(limit);
      final rows = await db.rawQuery(
        '''
        SELECT m.*,
               sa.name_ar AS surah_a_name,
               sb.name_ar AS surah_b_name
        FROM mutashabihat m
        LEFT JOIN surahs sa ON sa.surah_number = m.surah_a
        LEFT JOIN surahs sb ON sb.surah_number = m.surah_b
        WHERE ${clauses.join(' AND ')}
        ORDER BY (CASE WHEN m.surah_a != m.surah_b THEN 1 ELSE 0 END) DESC,
                 m.similarity DESC,
                 m.surah_a ASC,
                 m.ayah_a ASC
        LIMIT ?
        ''',
        args,
      );
      return rows.map(MutashabihEntry.fromMap).toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<MutashabihEntry>> getRandomMutashabihatForQuiz({int limit = 20}) async {
    try {
      final db = await _getDatabase();
      final rows = await db.rawQuery(
        '''
        SELECT m.*,
               sa.name_ar AS surah_a_name,
               sb.name_ar AS surah_b_name
        FROM mutashabihat m
        LEFT JOIN surahs sa ON sa.surah_number = m.surah_a
        LEFT JOIN surahs sb ON sb.surah_number = m.surah_b
        WHERE m.surah_a != m.surah_b AND m.category != 'exact'
        ORDER BY RANDOM()
        LIMIT ?
        ''',
        [limit],
      );
      return rows.map(MutashabihEntry.fromMap).toList(growable: false);
    } catch (_) {
      return const [];
    }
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
