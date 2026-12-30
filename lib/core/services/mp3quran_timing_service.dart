import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:zad_almumin/core/extentions/enum_extentions.dart';
import 'package:zad_almumin/core/utils/enums/enums.dart';
import 'package:zad_almumin/features/quran/data/models/ayah.dart';
import 'package:zad_almumin/features/quran/domain/entities/qiraah_riwayah.dart';
import 'package:zad_almumin/src/injection_container.dart';

class AyahTimingSegment {
  final int ayahNumber;
  final int startMs;
  final int endMs;

  const AyahTimingSegment({
    required this.ayahNumber,
    required this.startMs,
    required this.endMs,
  });

  factory AyahTimingSegment.fromJson(Map<String, dynamic> json) {
    return AyahTimingSegment(
      ayahNumber: int.tryParse('${json['ayah'] ?? 0}') ?? 0,
      startMs: int.tryParse('${json['start_time'] ?? 0}') ?? 0,
      endMs: int.tryParse('${json['end_time'] ?? 0}') ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'ayah': ayahNumber,
        'start_time': startMs,
        'end_time': endMs,
      };
}

class Mp3QuranReciterSource {
  final int? timingReadId;
  final String folderUrl;
  final bool padSurahCode;
  final String? bundledAssetPath;

  const Mp3QuranReciterSource({
    required this.timingReadId,
    required this.folderUrl,
    this.padSurahCode = true,
    this.bundledAssetPath,
  });

  String surahUrl(int surahNumber) {
    final code = padSurahCode ? surahNumber.toString().padLeft(3, '0') : '$surahNumber';
    return '$folderUrl$code.mp3';
  }
}

/// Unified MP3Quran v3 full-surah audio & exact millisecond ayah-timing service
/// supporting both Hafs and Shu'bah reciters (and any future Riwayah).
class Mp3QuranTimingService {
  Mp3QuranTimingService._();

  static final Map<String, List<AyahTimingSegment>> _memoryCache = {};
  static final Map<String, Map<int, List<AyahTimingSegment>>> _bundledCache = {};
  static Map<int, List<List<num>>>? _kufiToMadaniMap;
  static const String _kufiMadaniBlobKey = 'kufi_to_madani_ayah_map';

  static const Map<QuranReader, Mp3QuranReciterSource> _sources = {
    // --- Shu'bah 'an 'Asim (exact millisecond ayah-aligned reciters only) ---
    QuranReader.shubahAlHudhaifi: Mp3QuranReciterSource(
      timingReadId: 305,
      folderUrl: 'https://cdn.mp3quran.net/audio/ali-hudhaifi/r3/',
    ),
    QuranReader.shubahAhmadDeeban: Mp3QuranReciterSource(
      timingReadId: 276,
      folderUrl: 'https://cdn.mp3quran.net/audio/ahmad-deeban/r2/',
    ),
    QuranReader.shubahMuftahAlSaltani: Mp3QuranReciterSource(
      timingReadId: 195,
      folderUrl: 'https://media.way2quran.com/muftah-al-saltani/shubah-an-asim/',
    ),

    // --- Hafs 'an 'Asim (all 21 114-surah verified MP3Quran timed reads) ---
    QuranReader.yaserAldosary: Mp3QuranReciterSource(
      timingReadId: 92,
      folderUrl: 'https://cdn.mp3quran.net/audio/yasser-dosari/r1/',
    ),
    QuranReader.yaserAlsalamah: Mp3QuranReciterSource(
      timingReadId: 152,
      folderUrl: 'https://cdn.mp3quran.net/audio/yasser-salama/r1/',
    ),
    QuranReader.yaserAlsalamahHadr: Mp3QuranReciterSource(
      timingReadId: null,
      folderUrl: 'https://media.way2quran.com/yasser-salama/hafs-an-asim/hadr/',
      bundledAssetPath: 'yasser_salama_hadr_timings',
    ),
    QuranReader.ibrahimAldosary: Mp3QuranReciterSource(
      timingReadId: 178,
      folderUrl: 'https://cdn.mp3quran.net/audio/ibrahim-dosari/r1/',
    ),
    QuranReader.aymanSwaid: Mp3QuranReciterSource(
      timingReadId: 10925,
      folderUrl: 'https://cdn.mp3quran.net/audio/ayman-rushdi-swaid/r1/',
    ),
    QuranReader.alhasri: Mp3QuranReciterSource(
      timingReadId: 118,
      folderUrl: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r1/',
    ),
    QuranReader.almenshawi: Mp3QuranReciterSource(
      timingReadId: 112,
      folderUrl: 'https://cdn.mp3quran.net/audio/muhammad-minshawi/r1/',
    ),
    QuranReader.abdulBased: Mp3QuranReciterSource(
      timingReadId: 51,
      folderUrl: 'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r1/',
    ),
    QuranReader.alafasi: Mp3QuranReciterSource(
      timingReadId: 123,
      folderUrl: 'https://cdn.mp3quran.net/audio/mishary-alafasy/r1/',
    ),
    QuranReader.abdullahBasfar: Mp3QuranReciterSource(
      timingReadId: 60,
      folderUrl: 'https://cdn.mp3quran.net/audio/abdullah-basfar/r1/',
    ),
    QuranReader.abdullahMatroud: Mp3QuranReciterSource(
      timingReadId: 59,
      folderUrl: 'https://cdn.mp3quran.net/audio/abdullah-matrood/r1/',
    ),
    QuranReader.abuBakrAlshatiri: Mp3QuranReciterSource(
      timingReadId: 4,
      folderUrl: 'https://cdn.mp3quran.net/audio/abubakr-shatri/r1/',
    ),
    QuranReader.ahmedAlajamy: Mp3QuranReciterSource(
      timingReadId: 5,
      folderUrl: 'https://cdn.mp3quran.net/audio/ahmad-ajmi/r1/',
    ),
    QuranReader.haniRifai: Mp3QuranReciterSource(
      timingReadId: 89,
      folderUrl: 'https://cdn.mp3quran.net/audio/hani-rifai/r1/',
    ),
    QuranReader.abdullaahAwwaad: Mp3QuranReciterSource(
      timingReadId: 62,
      folderUrl: 'https://cdn.mp3quran.net/audio/abdullah-juhani/r1/',
    ),
    QuranReader.ahmedNeana: Mp3QuranReciterSource(
      timingReadId: 9,
      folderUrl: 'https://cdn.mp3quran.net/audio/ahmad-naina/r1/',
    ),
    QuranReader.akramAlALqimy: Mp3QuranReciterSource(
      timingReadId: 10,
      folderUrl: 'https://cdn.mp3quran.net/audio/akram-alaqmi/r1/',
    ),
    QuranReader.faresAbbad: Mp3QuranReciterSource(
      timingReadId: 81,
      folderUrl: 'https://cdn.mp3quran.net/audio/fares-abbad/r1/',
    ),
    QuranReader.maherAlmuaqly: Mp3QuranReciterSource(
      timingReadId: 102,
      folderUrl: 'https://cdn.mp3quran.net/audio/maher-muaiqly/r1/',
    ),
    QuranReader.nabilRifa3i: Mp3QuranReciterSource(
      timingReadId: 87,
      folderUrl: 'https://cdn.mp3quran.net/audio/nabil-rifai/r1/',
    ),
    QuranReader.naserAlqatami: Mp3QuranReciterSource(
      timingReadId: 86,
      folderUrl: 'https://cdn.mp3quran.net/audio/nasser-qatami/r1/',
    ),
    QuranReader.saoodAlShuraym: Mp3QuranReciterSource(
      timingReadId: 31,
      folderUrl: 'https://cdn.mp3quran.net/audio/saud-shuraim/r1/',
    ),
    QuranReader.mahmoudAliAlBanna: Mp3QuranReciterSource(
      timingReadId: 121,
      folderUrl: 'https://cdn.mp3quran.net/audio/mahmoud-banna/r1/',
    ),
    QuranReader.warshAbdulBasit: Mp3QuranReciterSource(
      timingReadId: 52,
      folderUrl: 'https://cdn.mp3quran.net/audio/abdulbasit-abdulsamad/r2/',
    ),
    // --- Warsh 'an Nafi' (verified MP3Quran timed reads) ---
    QuranReader.warshAlHusary: Mp3QuranReciterSource(
      timingReadId: 120,
      folderUrl: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r3/',
    ),
    QuranReader.warshOmarAlQazabri: Mp3QuranReciterSource(
      timingReadId: 80,
      folderUrl: 'https://cdn.mp3quran.net/audio/omar-kazabri/r1/',
    ),
    QuranReader.warshAlOyoonAlKoushi: Mp3QuranReciterSource(
      timingReadId: 16,
      folderUrl: 'https://cdn.mp3quran.net/audio/laayoun-kouchi/r1/',
    ),
    QuranReader.warshAhmadDeeban: Mp3QuranReciterSource(
      timingReadId: 301,
      folderUrl: 'https://cdn.mp3quran.net/audio/ahmad-deeban/r7/',
    ),
    // --- Qalun 'an Nafi' (verified MP3Quran timed reads) ---
    QuranReader.qalunAlHusary: Mp3QuranReciterSource(
      timingReadId: 270,
      folderUrl: 'https://cdn.mp3quran.net/audio/mahmoud-husary/r5/',
    ),
    QuranReader.qalunAlHudhaifi: Mp3QuranReciterSource(
      timingReadId: 75,
      folderUrl: 'https://cdn.mp3quran.net/audio/ali-hudhaifi/r2/',
    ),
    QuranReader.qalunAlTarabulsi: Mp3QuranReciterSource(
      timingReadId: 199,
      folderUrl: 'https://cdn.mp3quran.net/audio/ahmad-tarabulsi/r1/',
    ),
    QuranReader.qalunAlDokali: Mp3QuranReciterSource(
      timingReadId: 208,
      folderUrl: 'https://cdn.mp3quran.net/audio/dokali-alim/r1/',
    ),
    QuranReader.qalunAhmadDeeban: Mp3QuranReciterSource(
      timingReadId: 280,
      folderUrl: 'https://cdn.mp3quran.net/audio/ahmad-deeban/r5/',
    ),
  };

  static bool supportsFullSurahStream(QuranReader reader) => _sources.containsKey(reader);

  static bool hasExactAyahTiming(QuranReader reader) {
    final src = _sources[reader];
    return src != null && (src.timingReadId != null || src.bundledAssetPath != null);
  }

  static String? bundledTimingAssetPath(QuranReader reader) => _sources[reader]?.bundledAssetPath;

  static String? surahMp3Url(QuranReader reader, int surahNumber) {
    return _sources[reader]?.surahUrl(surahNumber);
  }

  static int? timingReadId(QuranReader reader) => _sources[reader]?.timingReadId;

  /// Loads exact millisecond ayah timing segments from bundled offline asset,
  /// or memory -> disk cache -> MP3Quran v3 API.
  static Future<List<AyahTimingSegment>> getSurahTimings(
    QuranReader reader,
    int surahNumber,
  ) async {
    final assetPath = bundledTimingAssetPath(reader);
    if (assetPath != null) {
      final surahMap = await _loadBundledAsset(assetPath);
      return surahMap[surahNumber] ?? const [];
    }

    final readId = timingReadId(reader);
    if (readId == null) return const [];

    final riwayah = reader.supportedRiwayah;
    final isMadani =
        riwayah == QiraahRiwayah.warshNafi || riwayah == QiraahRiwayah.qalunNafi;
    final cacheKey = '${readId}_$surahNumber';
    final cachedMem = _memoryCache[cacheKey];
    if (cachedMem != null) {
      return isMadani ? await _remapToKufiIfNeeded(surahNumber, cachedMem) : cachedMem;
    }

    File? diskFile;
    try {
      final dir = await getApplicationDocumentsDirectory();
      diskFile = File('${dir.path}/audio_timings/$cacheKey.json');
      if (await diskFile.exists()) {
        final raw = await diskFile.readAsString();
        final list = (json.decode(raw) as List<dynamic>)
            .map((e) => AyahTimingSegment.fromJson(Map<String, dynamic>.from(e as Map)))
            .where((s) => s.ayahNumber > 0)
            .toList(growable: false);
        if (list.isNotEmpty) {
          _memoryCache[cacheKey] = list;
          return isMadani ? await _remapToKufiIfNeeded(surahNumber, list) : list;
        }
      }
    } catch (_) {}

    // Fetch tiny JSON (~3KB) from official MP3Quran v3 timing endpoint
    try {
      final uri = Uri.parse(
        'https://www.mp3quran.net/api/v3/ayat_timing?surah=$surahNumber&read=$readId',
      );
      final resp = await http.get(uri).timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final decoded = json.decode(resp.body);
        if (decoded is List) {
          final segments = decoded
              .whereType<Map>()
              .map((e) => AyahTimingSegment.fromJson(Map<String, dynamic>.from(e)))
              .where((s) => s.ayahNumber > 0)
              .toList(growable: false);
          if (segments.isNotEmpty) {
            _memoryCache[cacheKey] = segments;
            if (diskFile != null) {
              try {
                await diskFile.parent.create(recursive: true);
                await diskFile.writeAsString(
                  json.encode(segments.map((s) => s.toJson()).toList()),
                );
              } catch (_) {}
            }
            return isMadani ? await _remapToKufiIfNeeded(surahNumber, segments) : segments;
          }
        }
      }
    } catch (_) {}

    return const [];
  }

  static Future<List<AyahTimingSegment>> _remapToKufiIfNeeded(
    int surahNumber,
    List<AyahTimingSegment> rawMadani,
  ) async {
    final map = await _loadKufiToMadaniMap();
    final entries = map[surahNumber];
    if (entries == null || entries.isEmpty) return rawMadani;
    return remapMadaniTimingsToKufi(rawMadani, entries);
  }

  static Future<Map<int, List<List<num>>>> _loadKufiToMadaniMap() async {
    if (_kufiToMadaniMap != null) return _kufiToMadaniMap!;
    try {
      final raw = await GetItManager.instance.mushafQiraatDataSource
          .getJsonBlob(_kufiMadaniBlobKey);
      if (raw == null || raw.isEmpty) return const {};
      final decoded = json.decode(raw) as Map<String, dynamic>;
      final parsed = <int, List<List<num>>>{};
      for (final e in decoded.entries) {
        final sNum = int.tryParse(e.key);
        if (sNum == null || e.value is! List) continue;
        parsed[sNum] = (e.value as List<dynamic>)
            .whereType<List<dynamic>>()
            .where((row) => row.length >= 3)
            .map((row) => <num>[row[0] as num, row[1] as num, row[2] as num])
            .toList(growable: false);
      }
      _kufiToMadaniMap = parsed;
      return parsed;
    } catch (_) {
      return const {};
    }
  }

  /// Remaps Madani Akhir (Warsh/Qalun, 6,214 ayahs) timing segments onto exact
  /// Kufi Mushaf ayah numbers (6,236 ayahs) so tapping/highlighting matches 100%.
  @visibleForTesting
  static List<AyahTimingSegment> remapMadaniTimingsToKufi(
    List<AyahTimingSegment> rawMadani,
    List<List<num>> kufiEntries,
  ) {
    if (rawMadani.isEmpty || kufiEntries.isEmpty) return rawMadani;
    final byMadani = <int, AyahTimingSegment>{
      for (final s in rawMadani) s.ayahNumber: s,
    };
    final remapped = <AyahTimingSegment>[];
    for (int i = 0; i < kufiEntries.length; i++) {
      final kufiAyah = i + 1;
      final mStart = kufiEntries[i][0].toInt();
      final mEnd = kufiEntries[i][1].toInt();
      final startFrac = kufiEntries[i][2].toDouble().clamp(0.0, 0.92);

      if (mStart == 0) {
        final firstMadani = byMadani[1] ?? rawMadani.first;
        remapped.add(
          AyahTimingSegment(
            ayahNumber: kufiAyah,
            startMs: 0,
            endMs: firstMadani.startMs > 0 ? firstMadani.startMs : firstMadani.endMs,
          ),
        );
        continue;
      }

      final segStart = byMadani[mStart];
      final segEnd = byMadani[mEnd] ?? segStart;
      if (segStart == null || segEnd == null) continue;

      final startSpan = segStart.endMs > segStart.startMs ? segStart.endMs - segStart.startMs : 0;
      final startMs = segStart.startMs + (startSpan * startFrac).round();

      int endMs = segEnd.endMs;
      if (i + 1 < kufiEntries.length) {
        final nextMStart = kufiEntries[i + 1][0].toInt();
        final nextFrac = kufiEntries[i + 1][2].toDouble().clamp(0.0, 0.95);
        if (nextMStart == mEnd && nextFrac > startFrac) {
          final endSpan = segEnd.endMs > segEnd.startMs ? segEnd.endMs - segEnd.startMs : 0;
          endMs = segEnd.startMs + (endSpan * nextFrac).round();
        }
      }
      if (endMs <= startMs) {
        endMs = startMs + 500;
      }
      remapped.add(
        AyahTimingSegment(
          ayahNumber: kufiAyah,
          startMs: startMs,
          endMs: endMs,
        ),
      );
    }
    return remapped.isNotEmpty ? remapped : rawMadani;
  }

  static Future<Map<int, List<AyahTimingSegment>>> _loadBundledAsset(String blobKey) async {
    final cached = _bundledCache[blobKey];
    if (cached != null) return cached;
    try {
      final raw = await GetItManager.instance.mushafQiraatDataSource.getJsonBlob(blobKey);
      if (raw == null || raw.isEmpty) return const {};
      final decoded = json.decode(raw) as Map<String, dynamic>;
      final surahsRaw = decoded['surahs'] as Map<String, dynamic>? ?? const {};
      final parsed = <int, List<AyahTimingSegment>>{};
      for (final entry in surahsRaw.entries) {
        final sNum = int.tryParse(entry.key);
        if (sNum == null) continue;
        final rows = entry.value as List<dynamic>;
        parsed[sNum] = rows
            .whereType<List<dynamic>>()
            .where((r) => r.length >= 3)
            .map(
              (r) => AyahTimingSegment(
                ayahNumber: (r[0] as num).toInt(),
                startMs: (r[1] as num).toInt(),
                endMs: (r[2] as num).toInt(),
              ),
            )
            .where((s) => s.ayahNumber > 0)
            .toList(growable: false);
      }
      _bundledCache[blobKey] = parsed;
      return parsed;
    } catch (_) {
      return const {};
    }
  }

  /// Returns exact millisecond start time for [ayahNumber], or null if unavailable.
  static int? findStartMsForAyah(List<AyahTimingSegment> segments, int ayahNumber) {
    if (segments.isEmpty) return null;
    for (final s in segments) {
      if (s.ayahNumber == ayahNumber) return s.startMs;
    }
    return null;
  }

  /// Returns the full `[startMs, endMs]` timing segment for [ayahNumber], or null.
  static AyahTimingSegment? findSegmentForAyah(
    List<AyahTimingSegment> segments,
    int ayahNumber,
  ) {
    if (segments.isEmpty) return null;
    for (final s in segments) {
      if (s.ayahNumber == ayahNumber && s.endMs > s.startMs) return s;
    }
    return null;
  }

  /// Resolves which ayah number is currently being recited at [positionMs].
  static int? findAyahAtPositionMs(List<AyahTimingSegment> segments, int positionMs) {
    if (segments.isEmpty) return null;
    AyahTimingSegment? best;
    for (final s in segments) {
      if (positionMs >= s.startMs && positionMs < s.endMs) {
        return s.ayahNumber;
      }
      if (s.startMs <= positionMs) {
        best = s;
      }
    }
    return best?.ayahNumber ?? segments.first.ayahNumber;
  }

  /// Character-weighted fallback ratio for reciters without server millisecond timestamps.
  /// Accounts for real Arabic character length of every ayah (plus Basmalah overhead).
  static double estimateCharWeightedRatio(List<Ayah> fullSurahAyahs, int targetAyahNumber) {
    if (targetAyahNumber <= 1 || fullSurahAyahs.isEmpty) return 0.0;

    final realAyahs = fullSurahAyahs
        .where((a) => !a.isBasmalah || a.surahNumber == 1)
        .toList(growable: false);
    if (realAyahs.isEmpty) return 0.0;

    final surahNum = realAyahs.first.surahNumber;
    // Non-Fatihah, non-Tawbah surahs start with spoken Basmalah (~24 chars)
    final basmalahWeight = (surahNum != 1 && surahNum != 9) ? 26.0 : 0.0;
    double beforeWeight = basmalahWeight;
    double totalWeight = basmalahWeight;

    for (final a in realAyahs) {
      final w = a.text.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED\s]'), '').length + 4.0;
      if (a.number < targetAyahNumber) {
        beforeWeight += w;
      }
      totalWeight += w;
    }

    if (totalWeight <= 0) return 0.0;
    return (beforeWeight / totalWeight).clamp(0.01, 0.97);
  }
}
