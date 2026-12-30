import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';

import '../database/i_database_manager.dart';
import '../database/tables/allah_names_favorite_table.dart';
import '../database/tables/azkar_favorite_table.dart';
import '../database/tables/tables.dart';
import '../packages/local_storage/local_storage.dart';
import '../utils/resources/app_storage_keys.dart';

class BackupPreview {
  final String rawJson;
  final Map<String, dynamic> storageMap;
  final Map<String, List<Map<String, dynamic>>> favoritesMap;
  final String exportedAt;
  final int khatmahPage;
  final int bookmarksCount;
  final int favoritesCount;
  final int tadabburCount;

  const BackupPreview({
    required this.rawJson,
    required this.storageMap,
    required this.favoritesMap,
    required this.exportedAt,
    required this.khatmahPage,
    required this.bookmarksCount,
    required this.favoritesCount,
    this.tadabburCount = 0,
  });
}

class AppBackupService {
  AppBackupService({
    required this.localStorage,
    this.databaseManager,
  });

  static const String appIdentifier = 'zad_almumin';
  static const int currentSchemaVersion = 2;

  static const List<String> _backedUpStorageKeys = [
    AppStorageKeys.theme,
    AppStorageKeys.locale,
    AppStorageKeys.pageIndex,
    AppStorageKeys.quranFontSize,
    AppStorageKeys.selectedReader,
    AppStorageKeys.markedPages,
    AppStorageKeys.markedAyahs,
    AppStorageKeys.selectedRiwayah,
    AppStorageKeys.compareRiwayah,
    AppStorageKeys.showQiraatDiffs,
    AppStorageKeys.mushafPaperTheme,
    AppStorageKeys.mushafLargeTextMode,
    AppStorageKeys.showTajweedColors,
    AppStorageKeys.khatmahPlan,
    AppStorageKeys.prayerCalculationMethod,
    AppStorageKeys.prayerMadhab,
    AppStorageKeys.prayerMinuteOffsets,
    AppStorageKeys.manualPrayerCity,
    AppStorageKeys.selectedAdhanVoice,
    AppStorageKeys.tasbihState,
    AppStorageKeys.quranPlaybackSpeed,
    AppStorageKeys.prayerAutoMuteSettings,
    AppStorageKeys.shakeToSilenceEnabled,
  ];

  static const List<String> _favoriteTables = [
    QuranFavoriteTable.tableName,
    HadithFavoriteTable.tableName,
    AzkarFavoriteTable.tableName,
    AllahNamesFavoriteTable.tableName,
    TadabburNoteTable.tableName,
  ];

  final ILocalStorage localStorage;
  final IDatabaseManager? databaseManager;

  static String _computeSha256(String canonicalDataJson) {
    return sha256.convert(utf8.encode(canonicalDataJson)).toString();
  }

  /// Recursively sorts JSON map keys for deterministic SHA-256 verification.
  static dynamic _canonicalize(dynamic value) {
    if (value is Map) {
      final sortedKeys = value.keys.map((k) => k.toString()).toList()..sort();
      return {
        for (final k in sortedKeys) k: _canonicalize(value[k]),
      };
    }
    if (value is List) {
      return value.map(_canonicalize).toList();
    }
    return value;
  }

  Future<String> exportBackupJson() async {
    final storageData = <String, dynamic>{};
    for (final key in _backedUpStorageKeys) {
      if (localStorage.hasData(key)) {
        final val = localStorage.read<dynamic>(key);
        if (val != null) {
          storageData[key] = _canonicalize(val);
        }
      }
    }

    final favoritesData = <String, List<Map<String, dynamic>>>{};
    final db = databaseManager;
    if (db != null) {
      for (final table in _favoriteTables) {
        try {
          final rows = await db.getAllRows(tableName: table);
          favoritesData[table] = rows
              .map((r) => Map<String, dynamic>.from(_canonicalize(r) as Map))
              .toList();
        } catch (_) {
          favoritesData[table] = const [];
        }
      }
    }

    final payloadData = _canonicalize({
      'storage': storageData,
      'favorites': favoritesData,
    }) as Map<String, dynamic>;

    final digest = _computeSha256(jsonEncode(payloadData));
    final envelope = {
      'app': appIdentifier,
      'schemaVersion': currentSchemaVersion,
      'exportedAt': DateTime.now().toIso8601String(),
      'sha256': digest,
      'data': payloadData,
    };

    return const JsonEncoder.withIndent('  ').convert(envelope);
  }

  Future<File> writeBackupTempFile() async {
    final jsonContent = await exportBackupJson();
    final tempDir = await getTemporaryDirectory();
    final now = DateTime.now();
    final stamp =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}';
    final file = File('${tempDir.path}/zad_almumin_backup_$stamp.json');
    await file.writeAsString(jsonContent, flush: true);
    return file;
  }

  /// Parses and verifies the backup JSON envelope and SHA-256 digest without
  /// modifying any stored data. Returns `null` if invalid or tampered.
  BackupPreview? parseAndVerify(String rawJson) {
    try {
      final decoded = jsonDecode(rawJson.trim());
      if (decoded is! Map) return null;
      if (decoded['app'] != appIdentifier) return null;
      final schema = decoded['schemaVersion'];
      if (schema is! int || schema > currentSchemaVersion || schema < 1) {
        return null;
      }
      final expectedHash = decoded['sha256']?.toString() ?? '';
      final rawData = decoded['data'];
      if (rawData is! Map) return null;

      final canonicalData = _canonicalize(rawData) as Map<String, dynamic>;
      final actualHash = _computeSha256(jsonEncode(canonicalData));
      if (expectedHash.isEmpty || actualHash != expectedHash) {
        return null;
      }

      final storageRaw = canonicalData['storage'];
      final favoritesRaw = canonicalData['favorites'];
      final storageMap = storageRaw is Map
          ? Map<String, dynamic>.from(storageRaw)
          : <String, dynamic>{};
      final favoritesMap = <String, List<Map<String, dynamic>>>{};
      int favCount = 0;
      int tadabburCount = 0;
      if (favoritesRaw is Map) {
        favoritesRaw.forEach((k, v) {
          if (v is List) {
            final list = v
                .whereType<Map>()
                .map((r) => Map<String, dynamic>.from(r))
                .toList();
            final tableKey = k.toString();
            favoritesMap[tableKey] = list;
            if (tableKey == TadabburNoteTable.tableName) {
              tadabburCount += list.length;
            } else {
              favCount += list.length;
            }
          }
        });
      }

      final khatmahRaw = storageMap[AppStorageKeys.khatmahPlan];
      int khatmahPage = 0;
      if (khatmahRaw is Map) {
        khatmahPage = (khatmahRaw['lastCompletedPage'] as num?)?.toInt() ?? 0;
      }

      final markedPages = storageMap[AppStorageKeys.markedPages];
      final markedAyahs = storageMap[AppStorageKeys.markedAyahs];
      final bookmarksCount = (markedPages is List ? markedPages.length : 0) +
          (markedAyahs is List ? markedAyahs.length : 0);

      return BackupPreview(
        rawJson: rawJson,
        storageMap: storageMap,
        favoritesMap: favoritesMap,
        exportedAt: decoded['exportedAt']?.toString() ?? '',
        khatmahPage: khatmahPage,
        bookmarksCount: bookmarksCount,
        favoritesCount: favCount,
        tadabburCount: tadabburCount,
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> restoreFromPreview(BackupPreview preview) async {
    for (final entry in preview.storageMap.entries) {
      if (_backedUpStorageKeys.contains(entry.key)) {
        await localStorage.write(entry.key, entry.value);
      }
    }

    final db = databaseManager;
    if (db != null) {
      for (final table in _favoriteTables) {
        final rows = preview.favoritesMap[table];
        if (rows == null) continue;
        try {
          for (final row in rows) {
            await db.insert(tableName: table, values: row);
          }
        } catch (_) {}
      }
    }

    return true;
  }

  Future<BackupPreview?> validateAndRestore(String rawJson) async {
    final preview = parseAndVerify(rawJson);
    if (preview == null) return null;
    await restoreFromPreview(preview);
    return preview;
  }
}
