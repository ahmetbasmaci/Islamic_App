import 'package:adhan/adhan.dart';

import '../../features/pray_times/data/models/praies_in_day_model.dart';
import '../packages/local_storage/local_storage.dart';
import '../utils/api/adhan/adhan_api.dart';
import '../utils/api/consumer/api_consumer.dart';
import '../utils/enums/enums.dart';
import '../utils/resources/app_storage_keys.dart';

/// Industry-standard 30-day rolling offline prayer calendar manager.
///
/// Combines:
/// 1. Monthly AlAdhan API batch caching (`/v1/calendar/{year}/{month}` — 1–2 HTTP
///    requests cover a full 30-day rolling window with exact API fidelity).
/// 2. Pure offline astronomical calculation (`adhan`) as an instant zero-latency
///    fallback for any uncached day or when completely offline.
/// 3. Per-prayer manual minute offsets applied dynamically on top of raw cached
///    timings so offset tweaks never require re-downloading.
class OfflinePrayerCalendarBuilder {
  OfflinePrayerCalendarBuilder._();

  static const int rollingDays = 30;

  static String isoDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static String buildMetaKey({
    required double latitude,
    required double longitude,
    required CalculationMethod method,
    required Madhab madhab,
  }) {
    return '${latitude.toStringAsFixed(2)}_${longitude.toStringAsFixed(2)}_${method.name}_${madhab.name}';
  }

  /// Reads raw (un-offset) cached API days for [metaKey] from [localStorage].
  static Map<String, PraiesInDayModel> readCachedRawDays(
    ILocalStorage? storage,
    String metaKey,
  ) {
    try {
      final raw = storage?.read(AppStorageKeys.prayerOfflineCalendarCache);
      if (raw is! Map) return {};
      if (raw['metaKey']?.toString() != metaKey) return {};
      final daysRaw = raw['days'];
      if (daysRaw is! Map) return {};
      final result = <String, PraiesInDayModel>{};
      daysRaw.forEach((key, value) {
        if (value is Map) {
          result[key.toString()] = PraiesInDayModel.fromCacheMap(value);
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  /// Returns a single cached day if present for [metaKey] and [date], with
  /// [minuteOffsets] applied.
  static PraiesInDayModel? readCachedDay({
    required ILocalStorage? storage,
    required String metaKey,
    required DateTime date,
    required Map<PrayTimeType, int> minuteOffsets,
  }) {
    final rawDays = readCachedRawDays(storage, metaKey);
    final hit = rawDays[isoDateKey(date)];
    if (hit == null) return null;
    return _applyOffsets(hit, minuteOffsets);
  }

  /// Checks whether [storage] already holds at least [minCoverageDays] upcoming
  /// API days starting from [startDate] for [metaKey].
  static bool hasFreshApiCoverage({
    required ILocalStorage? storage,
    required String metaKey,
    required DateTime startDate,
    int minCoverageDays = 14,
  }) {
    final cached = readCachedRawDays(storage, metaKey);
    if (cached.length < minCoverageDays) return false;
    final anchor = DateTime(startDate.year, startDate.month, startDate.day);
    for (int i = 0; i < minCoverageDays; i++) {
      if (!cached.containsKey(isoDateKey(anchor.add(Duration(days: i))))) {
        return false;
      }
    }
    return true;
  }

  /// Builds a guaranteed complete 30-day rolling calendar starting from
  /// [startDate]: uses cached/fetched API days whenever available and fills any
  /// remaining days with offline astronomical calculation, applying
  /// [minuteOffsets] uniformly to every day.
  static Map<String, PraiesInDayModel> buildRolling30DayCalendar({
    required double latitude,
    required double longitude,
    required DateTime startDate,
    required CalculationMethod method,
    required Madhab madhab,
    required Map<PrayTimeType, int> minuteOffsets,
    Map<String, PraiesInDayModel> preferredRawDays = const {},
    int daysCount = rollingDays,
  }) {
    final anchor = DateTime(startDate.year, startDate.month, startDate.day);
    final result = <String, PraiesInDayModel>{};

    for (int i = 0; i < daysCount; i++) {
      final d = anchor.add(Duration(days: i));
      final key = isoDateKey(d);
      final raw = preferredRawDays[key] ??
          PraiesInDayModel.fromOfflineCalculation(
            latitude: latitude,
            longitude: longitude,
            date: d,
            method: method,
            madhab: madhab,
          );
      result[key] = _applyOffsets(raw, minuteOffsets);
    }

    return result;
  }

  /// Fetches 1–2 calendar months from AlAdhan `/v1/calendar/{year}/{month}` to
  /// cover [rollingDays] ahead and persists the raw days in [storage].
  static Future<Map<String, PraiesInDayModel>> fetchAndCacheMonthlyApiDays({
    required ApiConsumer apiConsumer,
    required ILocalStorage? storage,
    required double latitude,
    required double longitude,
    required DateTime startDate,
    required CalculationMethod method,
    required Madhab madhab,
  }) async {
    final anchor = DateTime(startDate.year, startDate.month, startDate.day);
    final endDate = anchor.add(const Duration(days: rollingDays - 1));
    final monthsToFetch = <(int, int)>[
      (anchor.year, anchor.month),
      if (endDate.year != anchor.year || endDate.month != anchor.month)
        (endDate.year, endDate.month),
    ];

    final metaKey = buildMetaKey(
      latitude: latitude,
      longitude: longitude,
      method: method,
      madhab: madhab,
    );
    final merged = Map<String, PraiesInDayModel>.from(
      readCachedRawDays(storage, metaKey),
    );

    bool fetchedAny = false;
    for (final (year, month) in monthsToFetch) {
      try {
        final url = AdhanApi.monthlyCalendar(
          latitude: latitude,
          longitude: longitude,
          year: year,
          month: month,
          method: method,
          madhab: madhab,
        );
        final json = await apiConsumer.get(url, convertToJson: true);
        if (json is Map && json['data'] is List) {
          final list = json['data'] as List;
          for (final entry in list) {
            if (entry is! Map) continue;
            final dayMap = Map<String, dynamic>.from(entry);
            final model = PraiesInDayModel.fromAlAdhanDayMap(dayMap);
            final parsedKey = _isoKeyFromGregorianDDMMYYYY(model.gregorianDate);
            if (parsedKey != null) {
              merged[parsedKey] = model;
              fetchedAny = true;
            }
          }
        }
      } catch (_) {
        // Offline or transient network error — keep existing cache + offline math
      }
    }

    if (fetchedAny && storage != null) {
      // Prune entries older than yesterday so storage stays tiny (~4 KB)
      final cutoffKey = isoDateKey(anchor.subtract(const Duration(days: 1)));
      final trimmed = <String, Map<String, dynamic>>{};
      merged.forEach((k, v) {
        if (k.compareTo(cutoffKey) >= 0) {
          trimmed[k] = v.toCacheMap();
        }
      });
      try {
        await storage.write(AppStorageKeys.prayerOfflineCalendarCache, {
          'metaKey': metaKey,
          'days': trimmed,
        });
      } catch (_) {}
    }

    return merged;
  }

  static String? _isoKeyFromGregorianDDMMYYYY(String ddMmYyyy) {
    final parts = ddMmYyyy.trim().split(RegExp(r'[-/]'));
    if (parts.length != 3) return null;
    final d = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final y = int.tryParse(parts[2]);
    if (d == null || m == null || y == null) return null;
    return '${y.toString().padLeft(4, '0')}-${m.toString().padLeft(2, '0')}-${d.toString().padLeft(2, '0')}';
  }

  static PraiesInDayModel _applyOffsets(
    PraiesInDayModel raw,
    Map<PrayTimeType, int> offsets,
  ) {
    return raw.withMinuteOffsets(
      fajrOffset: offsets[PrayTimeType.fajr] ?? 0,
      duhrOffset: offsets[PrayTimeType.duhr] ?? 0,
      asrOffset: offsets[PrayTimeType.asr] ?? 0,
      maghribOffset: offsets[PrayTimeType.maghrib] ?? 0,
      ishaOffset: offsets[PrayTimeType.isha] ?? 0,
    );
  }
}
