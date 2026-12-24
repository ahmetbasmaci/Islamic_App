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
  Future<List<AyahDiffSummary>> getPageDiffs(int pageNumber);
  Future<List<AyahDiffSummary>> getAllDiffs({int? surahNumber});
  Future<List<SurahDiffGroup>> getSurahsWithDiffs();
  Future<List<WordDiffEntry>> getWordDiffsForSurah(int surahNumber);
  Future<List<WordDiffEntry>> getAllWordDiffs();
  Future<String?> getOfflineMuyassarTafseer(int surahNumber, int ayahNumber);
  Future<List<OfflineTafseerSearchHit>> searchQuranAndTafseerFts(
    String query, {
    bool tafseerOnly = false,
    int limit = 60,
  });
  Future<Map<int, MushafPageLayout>> prefetchAdjacent(int pageNumber);
  QiraahRiwayah getSavedRiwayah();
  Future<void> saveRiwayah(QiraahRiwayah riwayah);
  bool getSavedShowQiraatDiffs();
  Future<void> saveShowQiraatDiffs(bool showDiffs);
}

class MushafQiraatDataSource implements IMushafQiraatDataSource {
  static const String _dbFileName = 'mushaf_qiraat_v5.db';
  static const List<String> _legacyDbFileNames = [
    'mushaf_qiraat_v2.db',
    'mushaf_qiraat_v3.db',
    'mushaf_qiraat_v4.db',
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

        // Clean up older DB version files to save device storage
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
        } catch (_) {
          // Best-effort prefetch
        }
      }
    }
    return loaded;
  }

  @override
  Future<List<AyahDiffSummary>> getPageDiffs(int pageNumber) async {
    final db = await _getDatabase();
    final rows = await db.rawQuery(
      '''
      SELECT d.surah_number, s.name_ar, d.ayah_number, d.page, d.juz,
             d.hafs_ayah, d.shubah_ayah, d.diff_count
      FROM ayah_diffs d
      LEFT JOIN surahs s ON s.surah_number = d.surah_number
      WHERE d.page = ?
      ORDER BY d.surah_number ASC, d.ayah_number ASC
      ''',
      [pageNumber],
    );
    return rows.map(AyahDiffSummary.fromMap).toList();
  }

  @override
  Future<List<AyahDiffSummary>> getAllDiffs({int? surahNumber}) async {
    final db = await _getDatabase();
    final whereClause = surahNumber != null ? 'WHERE d.surah_number = ?' : '';
    final args = surahNumber != null ? [surahNumber] : <Object?>[];
    final rows = await db.rawQuery(
      '''
      SELECT d.surah_number, s.name_ar, d.ayah_number, d.page, d.juz,
             d.hafs_ayah, d.shubah_ayah, d.diff_count
      FROM ayah_diffs d
      LEFT JOIN surahs s ON s.surah_number = d.surah_number
      $whereClause
      ORDER BY d.surah_number ASC, d.ayah_number ASC
      ''',
      args,
    );
    return rows.map(AyahDiffSummary.fromMap).toList();
  }

  @override
  Future<List<SurahDiffGroup>> getSurahsWithDiffs() async {
    final db = await _getDatabase();
    final rows = await db.rawQuery(
      '''
      SELECT w.surah_number, s.name_ar, s.start_page, COUNT(*) AS diff_words_count
      FROM mushaf_words w
      LEFT JOIN surahs s ON s.surah_number = w.surah_number
      WHERE w.shubah_text IS NOT NULL AND w.is_ayah_end = 0
      GROUP BY w.surah_number
      ORDER BY w.surah_number ASC
      ''',
    );
    return rows.map(SurahDiffGroup.fromMap).toList();
  }

  @override
  Future<List<WordDiffEntry>> getWordDiffsForSurah(int surahNumber) async {
    final db = await _getDatabase();
    final rows = await db.rawQuery(
      '''
      SELECT w.id, w.surah_number, s.name_ar, w.ayah_number, w.page,
             w.hafs_text, w.shubah_text, w.diff_category, w.pronunciation_note
      FROM mushaf_words w
      LEFT JOIN surahs s ON s.surah_number = w.surah_number
      WHERE w.surah_number = ? AND w.shubah_text IS NOT NULL AND w.is_ayah_end = 0
      ORDER BY w.ayah_number ASC, w.word_index_in_ayah ASC
      ''',
      [surahNumber],
    );
    return rows.map(WordDiffEntry.fromMap).toList();
  }

  @override
  Future<List<WordDiffEntry>> getAllWordDiffs() async {
    final db = await _getDatabase();
    final rows = await db.rawQuery(
      '''
      SELECT w.id, w.surah_number, s.name_ar, w.ayah_number, w.page,
             w.hafs_text, w.shubah_text, w.diff_category, w.pronunciation_note
      FROM mushaf_words w
      LEFT JOIN surahs s ON s.surah_number = w.surah_number
      WHERE w.shubah_text IS NOT NULL AND w.is_ayah_end = 0
      ORDER BY w.surah_number ASC, w.ayah_number ASC, w.word_index_in_ayah ASC
      ''',
    );
    return rows.map(WordDiffEntry.fromMap).toList();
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
  bool getSavedShowQiraatDiffs() {
    return _localStorage.read<bool>(AppStorageKeys.showQiraatDiffs) ?? true;
  }

  @override
  Future<void> saveShowQiraatDiffs(bool showDiffs) async {
    await _localStorage.write(AppStorageKeys.showQiraatDiffs, showDiffs);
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
    // Standard Madinah 604-page Juz boundaries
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
