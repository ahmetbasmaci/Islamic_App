import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:path_provider/path_provider.dart';
import 'package:zad_almumin/core/extentions/dart_extention.dart';
import '../utils/enums/enums.dart';
import 'package:path/path.dart' as p;

abstract class IFilesService {
  Future<void> ensureInitialized();
  Future<void> deleteAyahFileIfExists(int surahNumber, int ayahNumber, QuranReader quranReader);
  Future<void> deleteSurahFileIfExists(int surahNumber, QuranReader quranReader);
  Future<void> deleteTafseerFileIfExists(int tafseerId);

  Future<bool> checkIfTafseerFileDownloaded(int tafseerId);
  Future<bool> checkIfAyahFileDownloaded(int surahNumber, int ayahNumber, QuranReader quranReader);
  Future<bool> checkIfSurahFileDownloaded(int surahNumber, QuranReader quranReader);

  String ayahPath(int surahNumber, int ayahNumber, QuranReader quranReader);
  String ayahFromSurahPath(int surahNumber, int ayahNumber, QuranReader quranReader);
  String surahFullMp3Path(int surahNumber, QuranReader quranReader);
  String tafseerFilePath(int tafseerId);
  Future<int> getAudioStorageBytesForReader(QuranReader reader);
  Future<void> deleteDownloadedSurahAudio(int surahNumber, QuranReader reader);
  Future<void> clearReaderAudioCache(QuranReader reader);
  Future<Set<int>> getDownloadedSurahNumbers(QuranReader reader);

  Future<void> writeDataIntoTafseerFileAsBytes(int tafseerId, List<int> data);
  Future<void> writeDataIntoSurahFileAsBytes(int surahNumber, QuranReader quranReader, List<int> data);
  Future<void> writeDataIntoAyahFileAsBytes(int surahNumber, int ayahNumber, QuranReader quranReader, List<int> data);

  Future<Map?> getTafseerFile(int tafseerId);
  Future<Map?> getSurahFile(int surahNumber, QuranReader quranReader);

  Future unArchiveAndSaveSurah(int surahNumber, QuranReader quranReader);
  Future unArchiveAndSaveTafseer(int tafseerId);
}

class FilesService implements IFilesService {
  static const int maxUncompressedBytes = 300 * 1024 * 1024; // 300 MB zip-bomb cap
  static const List<String> _legacyTafseerLocales = ['ar', 'en', 'tr'];

  Future<void>? _initFuture;

  FilesService() {
    _initFuture = _initFileDir();
  }

  @override
  Future<void> ensureInitialized() async {
    if (_filesDir.isNotEmpty) return;
    _initFuture ??= _initFileDir();
    await _initFuture;
  }

  Future<void> _initFileDir() async {
    _filesDir = (await getApplicationDocumentsDirectory()).path;
  }

  static String _filesDir = "";

  @override
  Future<void> deleteAyahFileIfExists(
    int surahNumber,
    int ayahNumber,
    QuranReader quranReader,
  ) async {
    await ensureInitialized();
    final file = File(ayahPath(surahNumber, ayahNumber, quranReader));
    if (await file.exists()) await file.delete();
  }

  @override
  Future<void> deleteSurahFileIfExists(int surahNumber, QuranReader quranReader) async {
    await ensureInitialized();
    final file = File(_surahPath(surahNumber, quranReader));
    if (await file.exists()) await file.delete();
  }

  @override
  Future<void> deleteTafseerFileIfExists(int tafseerId) async {
    await ensureInitialized();
    final file = File(_tafseerPath(tafseerId));
    if (await file.exists()) await file.delete();
    for (final loc in _legacyTafseerLocales) {
      final legacy = File('$_filesDir/tafseer_${loc}_$tafseerId.json');
      if (await legacy.exists()) {
        try {
          await legacy.delete();
        } catch (_) {}
      }
    }
  }

  @override
  String ayahPath(int surahNumber, int ayahNumber, QuranReader quranReader) {
    return '$_filesDir/quran_ayahs/${quranReader.name}/${surahNumber.formated3}_${ayahNumber.formated3}.mp3';
  }

  @override
  String ayahFromSurahPath(int surahNumber, int ayahNumber, QuranReader quranReader) {
    return '$_filesDir/quran_surahs/${quranReader.name}/${surahNumber.formated3}${ayahNumber.formated3}.mp3';
  }

  @override
  String surahFullMp3Path(int surahNumber, QuranReader quranReader) {
    return '$_filesDir/quran_surahs_full/${quranReader.name}/${surahNumber.formated3}.mp3';
  }

  @override
  String tafseerFilePath(int tafseerId) => _tafseerPath(tafseerId);

  @override
  Future<int> getAudioStorageBytesForReader(QuranReader reader) async {
    await ensureInitialized();
    int total = 0;
    final dirs = [
      Directory('$_filesDir/quran_surahs/${reader.name}'),
      Directory('$_filesDir/quran_surahs_full/${reader.name}'),
      Directory('$_filesDir/quran_ayahs/${reader.name}'),
    ];
    for (final dir in dirs) {
      if (!await dir.exists()) continue;
      await for (final entity in dir.list(recursive: true, followLinks: false)) {
        if (entity is File) {
          try {
            total += await entity.length();
          } catch (_) {}
        }
      }
    }
    return total;
  }

  @override
  Future<Set<int>> getDownloadedSurahNumbers(QuranReader reader) async {
    await ensureInitialized();
    final result = <int>{};
    final fullDir = Directory('$_filesDir/quran_surahs_full/${reader.name}');
    if (await fullDir.exists()) {
      await for (final entity in fullDir.list(followLinks: false)) {
        if (entity is File && entity.path.endsWith('.mp3')) {
          final base = p.basenameWithoutExtension(entity.path);
          final numVal = int.tryParse(base);
          if (numVal != null && await entity.length() > 1024) {
            result.add(numVal);
          }
        }
      }
    }
    final zipExtractedDir = Directory('$_filesDir/quran_surahs/${reader.name}');
    if (await zipExtractedDir.exists()) {
      await for (final entity in zipExtractedDir.list(followLinks: false)) {
        if (entity is File && entity.path.endsWith('.mp3')) {
          final base = p.basenameWithoutExtension(entity.path);
          if (base.length >= 6) {
            final numVal = int.tryParse(base.substring(0, 3));
            if (numVal != null && await entity.length() > 1024) {
              result.add(numVal);
            }
          }
        }
      }
    }
    return result;
  }

  @override
  Future<void> deleteDownloadedSurahAudio(int surahNumber, QuranReader reader) async {
    await ensureInitialized();
    final prefix = surahNumber.formated3;
    final fullFile = File(surahFullMp3Path(surahNumber, reader));
    if (await fullFile.exists()) await fullFile.delete();

    final surahDir = Directory('$_filesDir/quran_surahs/${reader.name}');
    if (await surahDir.exists()) {
      await for (final entity in surahDir.list(followLinks: false)) {
        if (entity is File && p.basename(entity.path).startsWith(prefix)) {
          try {
            await entity.delete();
          } catch (_) {}
        }
      }
    }
  }

  @override
  Future<void> clearReaderAudioCache(QuranReader reader) async {
    await ensureInitialized();
    final dirs = [
      Directory('$_filesDir/quran_surahs/${reader.name}'),
      Directory('$_filesDir/quran_surahs_full/${reader.name}'),
      Directory('$_filesDir/quran_ayahs/${reader.name}'),
    ];
    for (final dir in dirs) {
      if (await dir.exists()) {
        try {
          await dir.delete(recursive: true);
        } catch (_) {}
      }
    }
  }

  /// Migrates legacy locale-scoped `tafseer_{ar|en|tr}_<id>.json` files into
  /// the unified locale-independent `tafseer_<id>.json` path.
  Future<void> _migrateLegacyTafseerIfPresent(int tafseerId) async {
    final target = File(_tafseerPath(tafseerId));
    if (await target.exists()) return;
    for (final loc in _legacyTafseerLocales) {
      final legacy = File('$_filesDir/tafseer_${loc}_$tafseerId.json');
      if (await legacy.exists()) {
        try {
          await target.parent.create(recursive: true);
          await legacy.rename(target.path);
          return;
        } catch (_) {}
      }
    }
  }

  @override
  Future<bool> checkIfTafseerFileDownloaded(int tafseerId) async {
    await ensureInitialized();
    await _migrateLegacyTafseerIfPresent(tafseerId);
    final file = File(_tafseerPath(tafseerId));
    if (!await file.exists()) return false;
    return (await file.length()) > 2;
  }

  @override
  Future<bool> checkIfAyahFileDownloaded(int surahNumber, int ayahNumber, QuranReader quranReader) async {
    await ensureInitialized();
    String filePath = ayahPath(surahNumber, ayahNumber, quranReader);

    final file = File(filePath);
    if (!await file.exists()) return false;
    return await file.length() > 1024;
  }

  @override
  Future<bool> checkIfSurahFileDownloaded(int surahNumber, QuranReader quranReader) async {
    await ensureInitialized();
    String filePath = _surahPath(surahNumber, quranReader);
    return _checkIfFileExist(filePath);
  }

  @override
  Future<void> writeDataIntoSurahFileAsBytes(int surahNumber, QuranReader quranReader, List<int> data) async {
    await ensureInitialized();
    String filePath = _surahPath(surahNumber, quranReader);
    await _writeDataIntoFileAsBytes(filePath, data);
  }

  @override
  Future<void> writeDataIntoAyahFileAsBytes(
      int surahNumber, int ayahNumber, QuranReader quranReader, List<int> data) async {
    await ensureInitialized();
    String filePath = ayahPath(surahNumber, ayahNumber, quranReader);
    await _writeDataIntoFileAsBytes(filePath, data);
  }

  @override
  Future<void> writeDataIntoTafseerFileAsBytes(int tafseerId, List<int> data) async {
    await ensureInitialized();
    String filePath = _tafseerPath(tafseerId);
    await _writeAtomicBytes(filePath, data);
  }

  @override
  Future<Map?> getTafseerFile(int tafseerId) async {
    await ensureInitialized();
    await _migrateLegacyTafseerIfPresent(tafseerId);
    String filePath = _tafseerPath(tafseerId);
    return _getFile(filePath);
  }

  @override
  Future<Map?> getSurahFile(int surahNumber, QuranReader quranReader) async {
    await ensureInitialized();
    String filePath = _surahPath(surahNumber, quranReader);
    return _getFile(filePath);
  }

  @override
  Future unArchiveAndSaveTafseer(int tafseerId) async {
    await ensureInitialized();
    String filePath = _tafseerPath(tafseerId);
    return _unArchiveAndSave(filePath);
  }

  @override
  Future unArchiveAndSaveSurah(int surahNumber, QuranReader quranReader) async {
    await ensureInitialized();
    String filePath = _surahPath(surahNumber, quranReader);
    return _unArchiveAndSave(filePath);
  }

  Future<void> _writeDataIntoFileAsBytes(String filePath, List<int> data) async {
    File file = await File(filePath).create(recursive: true);
    await file.writeAsBytes(data, mode: FileMode.append);
  }

  Future<void> _writeAtomicBytes(String filePath, List<int> data) async {
    final target = File(filePath);
    await target.parent.create(recursive: true);
    final part = File('$filePath.part');
    if (await part.exists()) await part.delete();
    try {
      await part.writeAsBytes(data, flush: true);
      if (await target.exists()) await target.delete();
      await part.rename(target.path);
    } catch (_) {
      if (await part.exists()) {
        try {
          await part.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  /// Locale-independent Tafseer file path so switching UI language (AR/EN/TR)
  /// never hides already-downloaded books and never touches `BuildContext`.
  String _tafseerPath(int id) {
    return '$_filesDir/tafseer_$id.json';
  }

  String _surahPath(int surahNumber, QuranReader quranReader) {
    return '$_filesDir/quran_surahs/${quranReader.name}/${surahNumber.formated3}.zip';
  }

  Future<Map?> _getFile(String filePath) async {
    var file = File(filePath);
    if (await file.exists()) {
      var data = jsonDecode(await file.readAsString());
      return data;
    }
    return null;
  }

  @visibleForTesting
  static Future<void> extractZipArchive(String zipFilePath) {
    return Isolate.run(() => _extractZipInIsolate(zipFilePath));
  }

  Future<void> _unArchiveAndSave(String filePath) async {
    await extractZipArchive(filePath);
  }

  Future<bool> _checkIfFileExist(String filePath) {
    var file = File(filePath);
    return file.exists();
  }
}

/// Decodes and extracts [zipFilePath] inside a background isolate with strict
/// Zip-Slip path-traversal protection, cumulative uncompressed-size capping,
/// and automatic deletion of the temporary archive on success.
void _extractZipInIsolate(String zipFilePath) {
  final zippedFile = File(zipFilePath);
  final destDir = p.canonicalize(p.dirname(zipFilePath));
  Directory(destDir).createSync(recursive: true);

  final bytes = zippedFile.readAsBytesSync();
  final archive = ZipDecoder().decodeBytes(bytes);

  int totalExtractedBytes = 0;
  for (final entry in archive) {
    final normalizedName = entry.name.replaceAll('\\', '/');
    if (normalizedName.isEmpty ||
        normalizedName.startsWith('/') ||
        RegExp(r'^[a-zA-Z]:').hasMatch(normalizedName)) {
      throw const FormatException('Zip-Slip path traversal detected');
    }
    final outPath = p.canonicalize(p.join(destDir, normalizedName));
    if (!p.isWithin(destDir, outPath)) {
      throw const FormatException('Zip-Slip path traversal detected');
    }

    if (entry.isFile) {
      final content = entry.content as List<int>;
      totalExtractedBytes += content.length;
      if (totalExtractedBytes > FilesService.maxUncompressedBytes) {
        throw const FormatException('Archive exceeds maximum allowed size');
      }
      final outFile = File(outPath);
      outFile.createSync(recursive: true);
      outFile.writeAsBytesSync(content, flush: true);
    }
  }

  if (zippedFile.existsSync()) {
    zippedFile.deleteSync();
  }
}

class JsonObjectTransformer extends StreamTransformerBase<String, dynamic> {
  static final _openingBracketChar = '{'.codeUnitAt(0);
  static final _closingBracketChar = '}'.codeUnitAt(0);

  @override
  Stream<dynamic> bind(Stream<String> stream) async* {
    final sb = StringBuffer();
    var bracketsCount = 0;

    await for (final string in stream) {
      for (var i = 0; i < string.length; i++) {
        final current = string.codeUnitAt(i);
        sb.writeCharCode(current);

        if (current == _openingBracketChar) {
          bracketsCount++;
        }

        if (current == _closingBracketChar && --bracketsCount == 0) {
          yield json.decode(sb.toString());
          sb.clear();
        }
      }
    }
  }
}
